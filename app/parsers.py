import re
import json
import dateparser
from typing import Optional, Dict, List, Any

# ---------- Patterns ----------

CURRENCY_SIGNS = r"(?:\$|USD|€|EUR|£|GBP|₨|Rs\.?|RS\.?|PKR|AED|د\.إ|SAR|ر\.س|INR|₹)"

# Supports:
#  - 1,234.56
#  - 1.234,56
#  - 1200
#  - 1 200,00
#  - PKR4750.00 / PKR475000
#  - PKR45.000 (period as thousands separator)
#  - Rs. 1,234.56
#  - 1234.50
#  - 1,234
# Improved regex to catch more amount patterns
AMOUNT_RE = re.compile(
    rf"(?P<cur>{CURRENCY_SIGNS})?\s*(?P<amt>\d{{1,3}}(?:[.,\s]\d{{3}})*(?:[.,]\d{{1,2}})?|\d{{1,}}\.\d{{3}}(?!\d)|\d{{4,}}(?:\.\d{{2}})?|\d+\.\d{{2}}|\d+,\d{{2}})(?!\d)",
    flags=re.IGNORECASE
)

# Hints where the FINAL total usually lives
PRIMARY_TOTAL_HINTS = [
    "total bill amount",
    "bill amount",
    "grand total",
    "total amount",
    "net amount",
    "amount due",
    "balance due",
    "amount payable",
    "total to pay",
    "net payable",
    "total sale value",  # ⬅️ added as strong total hint
]

# Other "total"-ish locations (still useful but weaker)
TOTAL_HINTS = [
    # English (direct-ish)
    "grand total", "total amount", "transaction amount", "total",
    "subtotal", "sub total", "total sale value", "total sales",
    # EU / others
    "importo", "totale", "totale generale", "somma",
    "montant", "montant total", "total ttc",
    # Malay/Indonesian
    "jumlah dibayar", "total keseluruhan", "jumlah perlu dibayar",
    # Chinese
    "合计", "小计", "总计",
]

# Lines that usually are *not* the total we want
NEGATIVE_AMOUNT_HINTS = [
    "balance", "available balance", "closing balance", "opening balance",
    "card", "account", "acct", "terminal", "stan", "auth", "authorization",
    "atm", "tid", "reference", "ref", "points", "loyalty",
    "change", "change due",
]

NOT_MERCHANT_HINTS = [
    "receipt", "invoice", "tax", "gst", "vat", "ntn", "trn", "pos",
    "terminal", "cashier", "order", "table", "qty", "subtotal", "discount",
    "thank you", "date", "time", "served", "copy", "transaction", "tid",
    "mid", "auth", "ref", "card", "visa", "mastercard", "debit", "credit",
]

CATEGORY_KEYWORDS = {
    "grocery":  ["mart", "store", "supermarket", "grocery", "hyper", "cash & carry", "minimart", "hypermarket", "wholesale", "provisions"],
    "restaurant":["restaurant", "cafe", "coffee", "pizza", "burger", "bistro", "diner", "kitchen", "bbq", "bakery", "food", "eat", "dining", "grill"],
    "fuel":      ["fuel", "petrol", "diesel", "gas station", "pump", "shell", "total parco", "pso", "gasoline", "filling station"],
    "pharmacy":  ["pharmacy", "chemist", "medical store", "drug store", "medicines", "pharmaceutical"],
    "electronics":["electronics", "mobile", "computer", "laptop", "tech", "appliance", "phone", "smartphone", "tablet"],
    "clothing":  ["garments", "outfitters", "apparel", "cloth", "boutique", "fashion", "wear", "shoes", "footwear"],
    "transport": ["uber", "careem", "taxi", "ride", "bus", "railway", "airlines", "ticket", "transport", "metro"],
    "utilities": ["electric", "water", "gas bill", "utility", "internet", "ptcl", "lesco", "iesco", "sngpl", "wapda", "k-electric"],
    "shopping":  ["mall", "plaza", "shopping", "retail", "outlet", "sale", "discount"],
    "bills":     ["bill", "invoice", "payment", "due", "charge", "fee"],
    "health":    ["hospital", "clinic", "doctor", "medical", "health", "dental"],
    "education": ["school", "university", "college", "education", "tuition", "books"],
    "entertainment": ["cinema", "movie", "theater", "entertainment", "game", "gaming"],
    "services":  ["service", "repair", "maintenance", "cleaning"],
    "insurance": ["insurance", "premium", "policy"],
    "banking":   ["bank", "atm", "withdrawal", "deposit", "account"],
}

# Enhanced date patterns - more comprehensive
# Now handles dates with time attached (e.g., "15/01/201911:05:16AM" or "02/01/20192:47:14PM")
# CRITICAL FIX: Added support for day names (Monday, Tuesday, etc.) and OCR errors
DATE_CANDIDATE_RE = re.compile(
    r"(?<!\d)("
    r"[A-Za-z]{3,9}\d{1,2}[/-]\d{1,2}[/-]\d{2,4}|"  # Day name + date (e.g., "UENDREDI26-09-2008")
    r"\d{1,2}[/-]\d{1,2}[/-]\d{2,4}(?:\d{1,2}:\d{1,2}:\d{1,2}(?:AM|PM|am|pm))?|"  # DD/MM/YYYY with optional time
    r"\d{4}[/-]\d{1,2}[/-]\d{1,2}|"           # YYYY/MM/DD or YYYY-MM-DD
    r"\d{1,2}\.\d{1,2}\.\d{2,4}|"             # DD.MM.YYYY
    r"[A-Za-z]{3,9}\s+\d{1,2},?\s+\d{2,4}|"   # Month DD, YYYY or Month DD YY
    r"\d{1,2}\s+[A-Za-z]{3,9}\s+\d{2,4}|"     # DD Month YYYY or DD Month YY
    r"[A-Za-z]{3,9}\s+\d{1,2},?\s+\d{4}|"     # Month DD, YYYY (full year)
    r"\d{1,2}\s+[A-Za-z]{3,9}\s+\d{4}|"       # DD Month YYYY (full year)
    r"\d{1,2}(?:st|nd|rd|th)\s+[A-Za-z]{3,9}\s+\d{4}"  # 1st January 2024
    r")(?!\d)",
    flags=re.IGNORECASE,
)

# ---------- Amount handling (robust comma/dot logic) ----------

def _normalize_amount(text: str):
    """
    Normalize an extracted numeric string into a float.

    Handles:
      1,234.56   -> 1234.56
      1.234,56   -> 1234.56
      1,234      -> 1234
      1.234      -> 1234 (if looks like thousand sep)
      1200       -> 1200
      1 200,00   -> 1200.00
      Rs. 1,234.56 -> 1234.56
    """
    if not text or not text.strip():
        return None
    
    # Remove spaces & junk, keep digits, dot, comma
    t = re.sub(r"[^\d\.,]", "", text.replace(" ", ""))
    if not t:
        return None

    # No separators: plain integer
    if "," not in t and "." not in t:
        try:
            val = float(t)
            # Sanity check - reject obviously wrong values
            if val < 0 or val > 100_000_000:
                return None
            return val
        except Exception:
            return None

    def _handle_single_sep(num_str: str, sep: str) -> str:
        parts = num_str.split(sep)
        # Special case: if period and last part is exactly 3 digits (like "45.000")
        # and all middle parts are 3 digits, treat as thousands separator
        if sep == "." and len(parts) >= 2:
            if all(len(p) == 3 for p in parts[1:]):
                return "".join(parts)  # 45.000 -> 45000
        # If last part has 1–2 digits, treat as decimals
        if len(parts[-1]) in (1, 2):
            return num_str.replace(sep, ".")
        # If all middle parts length 3 -> thousand separator
        if len(parts) >= 2 and all(len(p) == 3 for p in parts[1:]):
            return "".join(parts)
        # Fallback: if last group <=2 digits -> decimals, else thousands
        if len(parts[-1]) <= 2:
            return num_str.replace(sep, ".")
        return "".join(parts)

    if "," in t and "." in t:
        # Right-most symbol is decimal mark
        last_comma = t.rfind(",")
        last_dot = t.rfind(".")
        if last_comma > last_dot:
            # 1.234,56 -> 1234.56
            t = t.replace(".", "").replace(",", ".")
        else:
            # 1,234.56 -> 1234.56
            t = t.replace(",", "")
    else:
        if "," in t:
            t = _handle_single_sep(t, ",")
        elif "." in t:
            t = _handle_single_sep(t, ".")

    try:
        val = float(t)
        # Sanity check - reject obviously wrong values
        if val < 0 or val > 100_000_000:
            return None
        return val
    except Exception:
        return None

# ---------- Currency helpers ----------

def _guess_currency(s: str):
    """Enhanced currency detection with better pattern matching"""
    s_up = s.upper()
    # More comprehensive patterns for each currency
    # PKR patterns (most common)
    if re.search(r"\b(PKR|PKR\.?|RS\.?|RS|₨|RUPEES?|PAKISTANI\s+RUPEES?)\b", s_up, re.IGNORECASE):
        return "PKR"
    # USD patterns
    if re.search(r"\b(USD|US\s*D|US\s*DOLLAR|DOLLARS?|\$)\b", s_up, re.IGNORECASE):
        return "USD"
    # EUR patterns
    if re.search(r"\b(EUR|EURO|EUROS?|€)\b", s_up, re.IGNORECASE):
        return "EUR"
    # GBP patterns
    if re.search(r"\b(GBP|POUND|POUNDS?|£|STERLING)\b", s_up, re.IGNORECASE):
        return "GBP"
    # AED patterns
    if re.search(r"\b(AED|DIRHAM|DIRHAMS?|د\.إ|UAE)\b", s_up, re.IGNORECASE):
        return "AED"
    # SAR patterns
    if re.search(r"\b(SAR|RIYAL|RIYALS?|ر\.س|SAUDI)\b", s_up, re.IGNORECASE):
        return "SAR"
    # INR patterns
    if re.search(r"\b(INR|₹|INDIAN\s+RUPEES?|RUPEES?)\b", s_up, re.IGNORECASE):
        return "INR"
    return None

def _detect_dominant_currency(text: str):
    """Enhanced dominant currency detection with more patterns"""
    counts = {"USD":0, "EUR":0, "GBP":0, "PKR":0, "AED":0, "SAR":0, "INR":0}
    up = text.upper()
    patterns = {
        "PKR":["PKR", "PKR.", "RS", "RS.", "₨", "RUPEES", "RUPEES", "PAKISTANI"],
        "USD":["USD", "US D", "US DOLLAR", "DOLLARS", "DOLLAR", "$"],
        "EUR":["EUR", "EURO", "EUROS", "€"],
        "GBP":["GBP", "POUND", "POUNDS", "£", "STERLING"],
        "AED":["AED", "DIRHAM", "DIRHAMS", "د.إ", "UAE"],
        "SAR":["SAR", "RIYAL", "RIYALS", "ر.س", "SAUDI"],
        "INR":["INR", "₹", "INDIAN RUPEES", "INDIAN RUPEES"],
    }
    for cur, pats in patterns.items():
        for p in pats:
            # Count occurrences (case-insensitive)
            counts[cur] += len(re.findall(re.escape(p), up, re.IGNORECASE))
    best = max(counts.items(), key=lambda kv: kv[1])
    return best[0] if best[1] > 0 else None

# ---------- Date extraction ----------

def _extract_date(lines):
    # Scan more lines and prioritize top section (where dates usually are)
    scan_priority = "\n".join(lines[:30])  # Top 30 lines (most receipts have date at top)
    scan_fallback = "\n".join(lines[-15:])  # Last 15 lines as fallback
    
    def _clean_date_candidate(candidate: str) -> str:
        """Extract just the date part from candidates that may have time attached"""
        # CRITICAL FIX: Handle day names attached to dates (e.g., "UENDREDI26-09-2008")
        # Remove day name prefix
        day_names = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday',
                     'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche',
                     'uen', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim']  # Common OCR errors
        candidate_lower = candidate.lower()
        for day in day_names:
            if candidate_lower.startswith(day):
                # Remove day name and extract date
                candidate = candidate[len(day):].strip()
                break
        
        # CRITICAL FIX: Handle OCR errors in years (e.g., "20223" -> "2022")
        # Fix years that are too long (likely OCR errors)
        year_fix_pattern = r'(\d{1,2}[/-]\d{1,2}[/-])(\d{5,})'
        match = re.search(year_fix_pattern, candidate)
        if match:
            year = match.group(2)
            # If year is 5+ digits, likely OCR error - take first 4 digits
            if len(year) >= 5:
                candidate = candidate.replace(year, year[:4])
        
        # Handle cases like "15/01/201911:05:16AM" or "02/01/20192:47:14PM"
        # Pattern: DD/MM/YYYY followed by time
        time_pattern = r'(\d{1,2}[/-]\d{1,2}[/-]\d{4})\d{1,2}:\d{1,2}:\d{1,2}(?:AM|PM|am|pm)'
        match = re.search(time_pattern, candidate, re.IGNORECASE)
        if match:
            return match.group(1)
        # Also handle cases where date and time are separated by space
        parts = candidate.split()
        for part in parts:
            if re.match(r'\d{1,2}[/-]\d{1,2}[/-]\d{2,4}', part):
                return part
        return candidate
    
    # Try priority section first
    candidates = DATE_CANDIDATE_RE.findall(scan_priority)
    for c in candidates:
        # Clean date candidate (remove time if present)
        cleaned = _clean_date_candidate(c)
        # Try multiple date parsing strategies
        dt = dateparser.parse(
            cleaned,
            settings={
                "PREFER_DAY_OF_MONTH": "first",
                "DATE_ORDER": "DMY",  # Common in many regions
                "PREFER_LOCALE_DATE_ORDER": True,
            },
        )
        if dt:
            # Validate date is reasonable (not too far in past/future)
            today = dateparser.parse("today").date()
            parsed_date = dt.date()
            # Accept dates from 10 years ago to 1 year in future
            if (today.year - 10) <= parsed_date.year <= (today.year + 1):
                return parsed_date.isoformat()
    
    # Try fallback section
    candidates = DATE_CANDIDATE_RE.findall(scan_fallback)
    for c in candidates:
        cleaned = _clean_date_candidate(c)
        dt = dateparser.parse(
            cleaned,
            settings={
                "PREFER_DAY_OF_MONTH": "first",
                "DATE_ORDER": "DMY",
                "PREFER_LOCALE_DATE_ORDER": True,
            },
        )
        if dt:
            today = dateparser.parse("today").date()
            parsed_date = dt.date()
            if (today.year - 10) <= parsed_date.year <= (today.year + 1):
                return parsed_date.isoformat()
    
    return None

# ---------- Merchant extraction ----------

def _is_probably_merchant(line: str) -> bool:
    low = line.lower()
    stripped = line.strip()
    if stripped.startswith("<!--") or stripped.endswith("-->"):
        return False
    if len(stripped) < 3:
        return False
    if any(h in low for h in NOT_MERCHANT_HINTS):
        return False

    letters = sum(ch.isalpha() for ch in stripped)
    digits = sum(ch.isdigit() for ch in stripped)

    if letters == 0:
        return False
    if digits > letters * 1.5:
        return False

    return True

def _clean_merchant_name(raw: str) -> str:
    """
    Clean up a merchant candidate: trim address parts, remove junk characters
    and phone/postal numbers, then keep 2–4 words.
    """
    address_indicators = [
        "main store", "branch", "location", "address",
        "km", "road", "rd", "street", "st", "avenue", "ave",
        "lane", "ln", "boulevard", "blvd",
        "sector", "block", "phase",
        "lahore", "karachi", "islamabad", "rawalpindi",
        "pakistan", "pk-", "postal", "zip", "code",
    ]

    cleaned = raw.strip()

    low = cleaned.lower()
    cut_pos = None
    for ind in address_indicators:
        idx = low.find(ind)
        if idx > 0:
            cut_pos = idx if cut_pos is None else min(cut_pos, idx)
    if cut_pos is not None:
        cleaned = cleaned[:cut_pos].strip()

    # Remove obvious junk (symbols, non-latin chars like 福, ### etc.)
    cleaned = re.sub(r"[^A-Za-z0-9 &'.\-]", " ", cleaned)
    cleaned = re.sub(r"\s+", " ", cleaned).strip()

    tokens = cleaned.split()

    def has_letter(tok: str) -> bool:
        return any(c.isalpha() for c in tok)

    # Drop leading non-alphabetic tokens (##, numbers, etc.)
    while tokens and not has_letter(tokens[0]):
        tokens.pop(0)

    # Remove tokens that look like pure phone/postal (>=4 digits, no letters)
    filtered = []
    for t in tokens:
        letters = sum(c.isalpha() for c in t)
        digits = sum(c.isdigit() for c in t)
        if digits >= 4 and letters == 0:
            continue
        filtered.append(t)
    tokens = filtered

    # CRITICAL FIX: Preserve business indicators (LTD, CO, etc.) - don't truncate too aggressively
    business_indicators = ['ltd', 'limited', 'co', 'company', 'corp', 'corporation', 
                          'pvt', 'private', 'inc', 'incorporated', 'sdn', 'bhd', 'sarl']
    has_business_indicator = any(ind in low for ind in business_indicators)
    
    # Keep more words if business indicator is present
    max_words = 6 if has_business_indicator else 4
    tokens = tokens[:max_words]

    cleaned = " ".join(tokens)
    cleaned = cleaned.strip(" ,-|•*")
    cleaned = re.sub(r"\s+", " ", cleaned)

    if len(cleaned) > 50:
        cleaned = cleaned[:50].strip()

    return cleaned

def _extract_merchant(lines):
    candidates = []

    # 0) "Welcome to..." pattern (highest priority)
    for idx, line in enumerate(lines[:30]):
        low = line.lower().strip()
        # Look for "welcome to", "visit us at", "thank you for visiting", etc.
        welcome_patterns = [
            r"welcome\s+to\s+([A-Za-z0-9 &'.\-]{3,60})",
            r"visit\s+us\s+at\s+([A-Za-z0-9 &'.\-]{3,60})",
            r"thank\s+you\s+for\s+visiting\s+([A-Za-z0-9 &'.\-]{3,60})",
            r"thanks\s+for\s+visiting\s+([A-Za-z0-9 &'.\-]{3,60})",
            r"at\s+([A-Za-z0-9 &'.\-]{3,60})\s+(?:store|location|branch)",
        ]
        for pattern in welcome_patterns:
            m = re.search(pattern, line, re.IGNORECASE)
            if m:
                raw = m.group(1).strip()
                cleaned = _clean_merchant_name(raw)
                if len(cleaned) >= 3:
                    # Very high score for welcome patterns
                    candidates.append((cleaned, 50 + (20 - idx)))  # Position bonus
                    break

    # 1) Top region (most receipts) - expanded to more lines
    for idx, line in enumerate(lines[:20]):  # Increased from 15 to 20
        raw = line.strip()
        if not raw:
            continue
        
        # CRITICAL FIX: Skip lines that start with quantities (menu items, not merchant names)
        # Pattern: lines starting with digits followed by text (e.g., "1SOUPEDU JOUR", "2COUUERT")
        if re.match(r'^\d+\s*[A-Za-z]', raw):
            continue  # Skip quantity lines (menu items)
        
        if not _is_probably_merchant(raw):
            continue

        cleaned = _clean_merchant_name(raw)
        if len(cleaned) < 3:
            continue

        score = 0
        L = len(cleaned)

        # Position bonus - earlier lines are more likely to be merchant
        # Top 3 lines get maximum bonus
        if idx < 3:
            score += 20  # Maximum bonus for top 3 lines
        elif idx < 5:
            score += 15  # High bonus for lines 3-5
        else:
            position_bonus = max(0, 15 - idx)
            score += position_bonus // 3  # Up to 5 points for position

        # Length preference
        if 4 <= L <= 30:
            score += 12  # Increased from 10
        elif 30 < L <= 50:
            score += 7   # Increased from 6
        elif 50 < L <= 70:
            score += 3
        else:
            score += 1

        letters = [c for c in cleaned if c.isalpha()]
        if letters:
            upper_ratio = sum(c.isupper() for c in letters) / len(letters)
            if upper_ratio > 0.6:
                score += 6  # Increased from 5
            elif upper_ratio > 0.4:
                score += 3  # Partial bonus

        biz_keywords = [
            "mart", "store", "supermarket", "market", "pharmacy",
            "hotel", "restaurant", "cafe", "bakery", "boutique",
            "electronics", "fashion", "cash & carry", "cash&carry",
            "pvt", "ltd", "limited", "co.", "company", "corporation",
            "shop", "center", "centre", "mall", "plaza", "complex",
            "services", "trading", "enterprises", "group",
        ]
        low = cleaned.lower()
        if any(k in low for k in biz_keywords):
            score += 8  # Increased from 6

        words = cleaned.split()
        if 1 <= len(words) <= 3:
            score += 5  # Increased from 4
        elif len(words) == 4:
            score += 3  # Increased from 2
        elif len(words) == 5:
            score += 1

        digits = sum(ch.isdigit() for ch in cleaned)
        if digits == 0:
            score += 3  # Increased from 2
        elif digits <= 2:  # Allow some digits (like "Store 24")
            score += 1

        # Penalty for lines that look like addresses, phone numbers, or emails
        if re.search(r'\d{4,}', cleaned):  # Long number sequences
            score -= 5
        if any(word in low for word in ["street", "road", "avenue", "lane", "block", "sector"]):
            score -= 10
        # Strong penalty for email addresses
        if re.search(r'@|email\s+ng|email:', low):
            score -= 30
        # Penalty for lines starting with "Email"
        if low.startswith("email"):
            score -= 25

        # Bonus for company registration patterns (SDN BHD, LTD, etc.)
        company_patterns = [
            r'\b(SDN\s+BHD|SDNBHD|LTD|LIMITED|CO\.|COMPANY|CORP|CORPORATION|PVT|PRIVATE)\b',
            r'\b(MARKETING|TRADING|ENTERPRISES|GROUP|HOLDINGS)\b',
        ]
        for pattern in company_patterns:
            if re.search(pattern, cleaned, re.IGNORECASE):
                score += 15  # Strong bonus for company indicators
                break

        candidates.append((cleaned, score))

    # 2) "Thank you ... visit us at XYZ" style (enhanced)
    for idx, line in enumerate(lines):
        low = line.lower()
        if any(phrase in low for phrase in ["thank you", "grazie", "merci", "danke", "thanks"]):
            # Enhanced patterns for merchant extraction
            patterns = [
                r"(?:at|from|da|de|von)\s+([A-Za-z0-9 &'.\-]{3,60})",
                r"visit\s+([A-Za-z0-9 &'.\-]{3,60})",
                r"([A-Za-z0-9 &'.\-]{3,60})\s+(?:store|location|branch|outlet)",
            ]
            for pattern in patterns:
                m = re.search(pattern, line, flags=re.IGNORECASE)
                if m:
                    raw = m.group(1).strip()
                    cleaned = _clean_merchant_name(raw)
                    if len(cleaned) >= 3:
                        # Higher score if near top
                        score = 15 if idx < 10 else 12
                        candidates.append((cleaned, score))
                        break

    if not candidates:
        return None

    best_name, _ = max(
        candidates,
        key=lambda item: (item[1], -len(item[0]))
    )
    return best_name

# ---------- Total extraction (stronger) ----------

def _extract_total(lines):
    best = None
    best_currency = None
    best_score = 0

    def score_amount(
        amt,
        cur,
        cur_txt,
        context,
        *,
        is_near_total=False,
        position_in_line=None,
        has_decimals=False,
        distance_from_total=None,
        is_primary_total_line=False,
        is_tax_line=False,
    ):
        score = 0
        context_low = context.lower()

        # CRITICAL FIX: Detect and penalize percentages (e.g., "8.375 %")
        if re.search(r'%\s*$|%\s*[^\d]|percent|pct', context_low):
            score -= 100  # Strong penalty for percentages
        
        # CRITICAL FIX: Detect and penalize receipt/invoice numbers
        # Pattern: numbers that look like receipt numbers (e.g., "010151/1", "NOTE 010151/1")
        receipt_patterns = [
            r'(?:note|receipt|invoice|ref|reference|no|number|#)\s*[:\-]?\s*\d{4,}',
            r'\d{5,}(?:[/\-]\d+)?',  # Long numbers with optional suffix (e.g., "010151/1")
        ]
        for pattern in receipt_patterns:
            if re.search(pattern, context_low):
                # Check if the amount matches the pattern (likely a receipt number)
                amt_str = str(int(amt)) if amt == int(amt) else str(amt)
                if re.search(amt_str.replace('.', r'\.'), context):
                    score -= 80  # Strong penalty for receipt numbers
                    break

        # Explicit currency text (PKR, $, etc.)
        if cur_txt:
            score += 10

        # Basic sanity range - more generous for larger purchases
        if 0.01 <= amt <= 10_000_000:  # Expanded range
            score += 5
        elif amt < 0.01:  # Too small, likely error
            score -= 20

        # Final total usually sits on a primary "total bill amount" style line
        if is_primary_total_line:
            score += 35

        # General "total" neighbourhood
        if is_near_total:
            score += 25

        if position_in_line == "after_total":
            score += 15

        # Decimal bonus (4750.00 vs 384000)
        if has_decimals:
            score += 6

        # Size bonuses:
        #   - strong when near "total" (we want 4750 > 200)
        #   - weaker otherwise (so ATM balance 34956 doesn't beat 45)
        if is_near_total or is_primary_total_line:
            if amt >= 100:
                score += 6
            if amt >= 1000:
                score += 10
        else:
            if amt >= 100:
                score += 1
            if amt >= 1000:
                score += 1

        # Penalise huge values (balances, IDs) - but be more lenient
        if amt > 1_000_000:  # Very unlikely to be a receipt total
            score -= 80
        elif amt > 500_000:
            score -= 50
        elif amt > 100_000:
            score -= 30
        elif amt > 50_000:
            score -= 15  # Reduced penalty
        elif amt > 10_000:
            score -= 5   # Reduced penalty

        # Distance from "total" keyword
        if distance_from_total is not None and distance_from_total >= 0:
            score += max(0, 20 - distance_from_total / 4.0)

        # Tax-only lines (e.g. "Total Tax Charge 16% ... 370.35")
        if is_tax_line:
            score -= 25

        # Balance / change etc.
        if "balance due" not in context_low:
            if any(h in context_low for h in NEGATIVE_AMOUNT_HINTS):
                score -= 25

        return score

    # ---- First pass: around TOTAL words ----
    candidates_near_total = []

    for idx, raw in enumerate(lines):
        line_lower = raw.lower()
        if not any(h in line_lower for h in TOTAL_HINTS):
            continue

        is_primary_line = any(p in line_lower for p in PRIMARY_TOTAL_HINTS)
        is_tax_line = "tax" in line_lower and "total" in line_lower and "amount" not in line_lower

        # Check amounts on the SAME line as "TOTAL:" first (highest priority)
        for m in AMOUNT_RE.finditer(raw):
            cur_txt = m.group("cur") or ""
            amt_text = m.group("amt")
            amt = _normalize_amount(amt_text)
            if amt is None:
                continue

            # CRITICAL FIX: Skip amounts that are clearly percentages
            # Check if "%" appears near the amount in the line
            match_start, match_end = m.span()
            context_around_match = raw[max(0, match_start-10):min(len(raw), match_end+10)]
            if '%' in context_around_match or 'percent' in context_around_match.lower():
                continue  # Skip percentage values
            
            # CRITICAL FIX: Skip amounts that look like receipt/invoice numbers
            # Check if amount appears in context of receipt/invoice number patterns
            receipt_keywords = ['note', 'receipt', 'invoice', 'ref', 'reference', 'no', 'number', '#']
            if any(kw in raw[max(0, match_start-20):match_start].lower() for kw in receipt_keywords):
                # Likely a receipt number, skip it
                continue

            # Find position of "total" keyword in this line
            total_keyword_pos = -1
            for hint in TOTAL_HINTS:
                pos = line_lower.find(hint)
                if pos >= 0:
                    total_keyword_pos = pos
                    break

            amount_start = m.start()
            position_in_line = (
                "after_total"
                if total_keyword_pos >= 0 and amount_start > total_keyword_pos
                else None
            )
            distance_from_total = (
                amount_start - total_keyword_pos
                if total_keyword_pos >= 0 else None
            )

            has_decimals = bool(re.search(r"[.,]\d{1,2}(?!\d)", amt_text))
            cur = _guess_currency(cur_txt) or _guess_currency(raw) or "USD"

            # Extra bonus for amounts on the same line as "TOTAL:"
            same_line_bonus = 40 if total_keyword_pos >= 0 else 0

            score = score_amount(
                amt,
                cur,
                cur_txt,
                raw,
                is_near_total=True,
                position_in_line=position_in_line,
                has_decimals=has_decimals,
                distance_from_total=distance_from_total,
                is_primary_total_line=is_primary_line,
                is_tax_line=is_tax_line,
            ) + same_line_bonus

            candidates_near_total.append((amt, cur, score))

            if score > best_score:
                best, best_currency, best_score = amt, cur, score

        # Also check adjacent lines (but with lower priority)
        start_idx = max(0, idx - 1)
        end_idx = min(len(lines), idx + 3)  # Check next 2 lines after TOTAL
        for adj_idx in range(start_idx, end_idx):
            if adj_idx == idx:  # Skip same line (already processed above)
                continue
            adj_line = lines[adj_idx]
            for m in AMOUNT_RE.finditer(adj_line):
                cur_txt = m.group("cur") or ""
                amt_text = m.group("amt")
                amt = _normalize_amount(amt_text)
                if amt is None:
                    continue

                has_decimals = bool(re.search(r"[.,]\d{1,2}(?!\d)", amt_text))
                cur = _guess_currency(cur_txt) or _guess_currency(adj_line) or "USD"

                # Lower bonus for adjacent lines
                adjacent_bonus = 20 if abs(adj_idx - idx) == 1 else 10

                score = score_amount(
                    amt,
                    cur,
                    cur_txt,
                    adj_line,
                    is_near_total=True,
                    has_decimals=has_decimals,
                    is_primary_total_line=is_primary_line,
                    is_tax_line=is_tax_line,
                ) + adjacent_bonus

                candidates_near_total.append((amt, cur, score))

                if score > best_score:
                    best, best_currency, best_score = amt, cur, score

    # Prefer best-scoring near-total candidate; if tie, prefer larger amount
    if candidates_near_total:
        candidates_near_total.sort(
            key=lambda x: (x[2], x[0]),  # score, then amount
            reverse=True,
        )
        if candidates_near_total[0][2] >= best_score:
            best, best_currency, best_score = candidates_near_total[0]

    # ---- Second pass: by currency lines (PKR, USD, etc.) ----
    for cur_code in ["PKR", "USD", "EUR", "GBP", "AED", "SAR", "INR"]:
        if best_currency == cur_code and best_score > 40:
            continue
        for line in lines:
            if cur_code.lower() not in line.lower():
                continue
            for m in AMOUNT_RE.finditer(line):
                cur_txt = m.group("cur") or ""
                amt_text = m.group("amt")
                amt = _normalize_amount(amt_text)
                if amt is None:
                    continue
                cur = _guess_currency(cur_txt) or _guess_currency(line)
                if cur != cur_code:
                    continue

                line_low = line.lower()
                is_near_total = any(h in line_low for h in TOTAL_HINTS)
                is_primary_line = any(p in line_low for p in PRIMARY_TOTAL_HINTS)
                is_tax_line = "tax" in line_low and "total" in line_low and "amount" not in line_low
                has_decimals = bool(re.search(r"[.,]\d{1,2}(?!\d)", amt_text))

                score = score_amount(
                    amt,
                    cur,
                    cur_txt,
                    line,
                    is_near_total=is_near_total,
                    has_decimals=has_decimals,
                    is_primary_total_line=is_primary_line,
                    is_tax_line=is_tax_line,
                )

                if score > best_score:
                    best, best_currency, best_score = amt, cur, score

    # ---- Third pass: generic fallback ----
    if best is None or best_score < 20:  # Lowered threshold from 25 to 20
        all_amounts = []
        for line in lines:
            for m in AMOUNT_RE.finditer(line):
                cur_txt = m.group("cur") or ""
                amt_text = m.group("amt")
                amt = _normalize_amount(amt_text)
                if amt is not None and 0.01 <= amt <= 10_000_000:  # Expanded range
                    cur = _guess_currency(cur_txt) or _guess_currency(line) or None
                    has_decimals = bool(re.search(r"[.,]\d{1,2}(?!\d)", amt_text))
                    # Skip if line contains negative hints
                    line_low = line.lower()
                    if not any(h in line_low for h in NEGATIVE_AMOUNT_HINTS):
                        all_amounts.append((amt, cur, line, has_decimals, cur_txt))

        if all_amounts:
            scored_amounts = []
            for item in all_amounts:
                # Handle both tuple formats
                if len(item) == 5:
                    amt, cur, line, has_decimals, cur_txt = item
                else:
                    amt, cur, line, has_decimals = item
                    cur_txt = ""
                
                line_low = line.lower()
                is_near_total = any(h in line_low for h in TOTAL_HINTS)
                base = 25 if is_near_total else 5  # Increased base score
                size_bonus = min(amt / 500.0, 12.0)  # Increased max
                dec_bonus = 6 if has_decimals else 0  # Increased bonus
                currency_bonus = 8 if cur_txt else 0  # Bonus for explicit currency
                score = base + size_bonus + dec_bonus + currency_bonus
                
                # More lenient penalties
                if amt > 1_000_000:
                    score -= 80
                elif amt > 500_000:
                    score -= 50
                elif amt > 100_000:
                    score -= 30
                elif amt > 50_000:
                    score -= 15
                elif amt > 10_000:
                    score -= 5
                
                if any(h in line_low for h in NEGATIVE_AMOUNT_HINTS):
                    score -= 30  # Increased penalty
                
                scored_amounts.append((amt, cur, score))

            if scored_amounts:
                scored_amounts.sort(key=lambda x: x[2], reverse=True)
                if scored_amounts[0][2] > best_score:
                    best, best_currency = scored_amounts[0][0], scored_amounts[0][1]

    # Final currency fallback
    if best_currency is None:
        dom = _detect_dominant_currency("\n".join(lines))
        if dom:
            best_currency = dom

    return best, (best_currency or "USD")

# ---------- Category ----------

def _classify_category(merchant, text):
    """Enhanced category classification with weighted scoring"""
    s = (merchant or "") + "\n" + text
    s_low = s.lower()
    score = {k: 0 for k in CATEGORY_KEYWORDS}
    
    # Merchant name gets higher weight (3x)
    merchant_low = (merchant or "").lower()
    for cat, keys in CATEGORY_KEYWORDS.items():
        for kw in keys:
            kw_low = kw.lower()
            # Check in merchant name (higher weight)
            if kw_low in merchant_low:
                score[cat] += 3
            # Check in full text (normal weight)
            if kw_low in s_low:
                score[cat] += 1
    
    # Additional context-based detection
    # Food-related patterns
    if any(word in s_low for word in ["menu", "order", "table", "waiter", "tip"]):
        score["restaurant"] += 2
    
    # CRITICAL FIX: Item-based classification - detect food items
    food_items = ["chicken", "croissant", "pizza", "burger", "steak", "soup", "tiramisu", 
                  "baguette", "smoothie", "the", "coffee", "tea", "pasta", "salad",
                  "sandwich", "pie", "cake", "bread", "rice", "noodles"]
    if any(item in s_low for item in food_items):
        score["restaurant"] += 3  # Strong indicator for restaurant
    
    # Shopping patterns
    if any(word in s_low for word in ["item", "quantity", "qty", "discount", "sale"]):
        score["shopping"] += 2
    
    # Bill patterns
    if any(word in s_low for word in ["invoice", "bill no", "invoice no", "receipt no"]):
        score["bills"] += 2
    
    cat = max(score.items(), key=lambda kv: kv[1])[0]
    return cat if score[cat] > 0 else "other"

# ---------- Convert OCR Text to JSON ----------

def _get_extraction_hints() -> Dict[str, Any]:
    """
    Provides hints and guidance for extracting important information from OCR JSON.
    This helps understand where to look for key fields.
    """
    return {
        "date": {
            "description": "Extract date from receipt",
            "hints": [
                "Look in 'date_candidates' array - contains all date patterns found",
                "Check top 30 lines first (most receipts have date at top)",
                "Check last 15 lines as fallback",
                "Common patterns: DD/MM/YYYY, YYYY-MM-DD, Month DD YYYY",
                "Best candidate: First valid date in reasonable range (10 years ago to 1 year future)",
                "Use 'line_number' to find context in 'lines' array"
            ],
            "extraction_priority": [
                "1. Check date_candidates[0] (first found, usually most relevant)",
                "2. Verify date is in reasonable range",
                "3. Check line_number to see context",
                "4. Use 'raw_text' for original format"
            ]
        },
        "merchant": {
            "description": "Extract merchant/store name from receipt",
            "hints": [
                "Look in 'merchant_candidates' array - contains all merchant name candidates",
                "Highest priority: Lines with 'Welcome to...' patterns (score 50+)",
                "Second priority: Top 3 lines of receipt (score 20+)",
                "Third priority: 'Thank you...' patterns (score 12-15)",
                "Check 'line_number' - lower numbers (0-5) are more likely to be merchant",
                "Merchant usually appears at the very top of receipt",
                "Look for business keywords: mart, store, restaurant, cafe, pharmacy, etc.",
                "Avoid lines with addresses, phone numbers, or too many digits"
            ],
            "extraction_priority": [
                "1. Check merchant_candidates sorted by line_number (ascending)",
                "2. Prefer candidates from line_number 0-5",
                "3. Look for 'Welcome to' or 'Thank you' patterns in raw_text",
                "4. Verify merchant name is 3-50 characters, mostly letters"
            ]
        },
        "amount": {
            "description": "Extract total amount from receipt",
            "hints": [
                "Look in 'amounts' array - contains all amounts found in receipt",
                "Highest priority: Amounts near 'total' keywords (score 35+)",
                "Check 'line' field for context - look for 'Total', 'Grand Total', 'Amount Due'",
                "Best amount usually has:",
                "  - Currency indicator (PKR, USD, $, etc.)",
                "  - Decimal places (.00, .50, etc.)",
                "  - Reasonable range (0.01 to 10,000,000)",
                "  - Near 'total' keyword in same line",
                "Avoid: balances, card numbers, phone numbers, transaction IDs",
                "Use 'line_number' to find context in 'lines' array"
            ],
            "extraction_priority": [
                "1. Filter amounts where line contains 'total' (case-insensitive)",
                "2. Prefer amounts with currency indicator",
                "3. Prefer amounts with decimal places",
                "4. Prefer larger amounts (but not too large - avoid balances)",
                "5. Check line_number - usually in middle to bottom of receipt"
            ]
        },
        "currency": {
            "description": "Extract or determine currency from receipt",
            "hints": [
                "Check 'amounts' array - each amount has 'currency' field",
                "Look for currency symbols: PKR, USD, $, €, £, ₨, ₹, etc.",
                "Most common currencies: PKR, USD, EUR, GBP, AED, SAR, INR",
                "If user has preferred currency, use that (100% accuracy)",
                "Otherwise, use currency from the best amount candidate",
                "Check 'raw_text' in amounts for currency indicators",
                "Dominant currency in text is usually correct"
            ],
            "extraction_priority": [
                "1. Use user's preferred currency if provided (100% accuracy)",
                "2. Check currency from best amount candidate",
                "3. Count currency occurrences in all amounts",
                "4. Use most frequent currency found",
                "5. Default to 'PKR' if no currency detected"
            ]
        },
        "category": {
            "description": "Classify receipt category",
            "hints": [
                "Analyze merchant name and full text for keywords",
                "Merchant name matches get 3x weight (more important)",
                "Full text matches get 1x weight",
                "Context patterns add bonus points:",
                "  - Restaurant: menu, order, table, waiter, tip",
                "  - Shopping: item, quantity, qty, discount, sale",
                "  - Bills: invoice, bill no, invoice no, receipt no",
                "Common categories: grocery, restaurant, fuel, pharmacy, electronics, clothing, transport, shopping, bills, health, education, entertainment, services, utilities, insurance, banking, other",
                "Check merchant name first - it's most reliable indicator"
            ],
            "extraction_priority": [
                "1. Check merchant name for category keywords (3x weight)",
                "2. Check full text for category keywords (1x weight)",
                "3. Look for context patterns (menu, order, item, invoice, etc.)",
                "4. Use category with highest score",
                "5. Default to 'other' if no matches found"
            ]
        },
        "general": {
            "tips": [
                "All arrays (amounts, date_candidates, merchant_candidates) are sorted by relevance",
                "First item in array is usually the best candidate",
                "Use 'line_number' to find full context in 'lines' array",
                "Check 'raw_text' to see original OCR format",
                "Metadata provides counts and extraction method",
                "JSON structure preserves all OCR data for future analysis"
            ]
        }
    }

def ocr_text_to_json(full_text: str) -> Dict[str, Any]:
    """
    Convert raw OCR text to structured JSON format.
    This creates a complete JSON representation of the receipt.
    """
    # Preserve line breaks; normalize only spaces/tabs inside lines
    full_text = full_text.replace('\r\n', '\n').replace('\r', '\n')
    
    raw_lines = full_text.split('\n')
    lines = []
    for ln in raw_lines:
        # collapse spaces/tabs inside the line
        ln = re.sub(r'[ \t]+', ' ', ln).strip()
        if not ln or len(ln) < 2:  # Skip very short lines
            continue
        # split table-style OCR into smaller segments too
        segments = [seg.strip() for seg in ln.split("|") if seg.strip()]
        if len(segments) > 1:
            lines.extend(segments)
        else:
            lines.append(ln)
    
    # If we have very few lines, try splitting by tabs or multiple spaces
    if len(lines) < 5:
        expanded_lines = []
        for ln in lines:
            parts = re.split(r'\t+|\s{3,}', ln)
            expanded_lines.extend([p.strip() for p in parts if p.strip()])
        if expanded_lines:
            lines = expanded_lines
    
    # Extract all amounts found in the text
    all_amounts = []
    for idx, line in enumerate(lines):
        for m in AMOUNT_RE.finditer(line):
            cur_txt = m.group("cur") or ""
            amt_text = m.group("amt")
            amt = _normalize_amount(amt_text)
            if amt is not None and 0.01 <= amt <= 10_000_000:
                cur = _guess_currency(cur_txt) or _guess_currency(line) or None
                all_amounts.append({
                    "amount": amt,
                    "currency": cur,
                    "line": line,
                    "line_number": idx,
                    "raw_text": amt_text
                })
    
    # Extract all date candidates
    date_candidates = []
    for idx, line in enumerate(lines):
        matches = DATE_CANDIDATE_RE.findall(line)
        for match in matches:
            # Clean date candidate (remove time if present)
            # Handle cases like "15/01/201911:05:16AM" or "02/01/20192:47:14PM"
            time_pattern = r'(\d{1,2}[/-]\d{1,2}[/-]\d{4})\d{1,2}:\d{1,2}:\d{1,2}(?:AM|PM|am|pm)'
            time_match = re.search(time_pattern, match, re.IGNORECASE)
            if time_match:
                cleaned_match = time_match.group(1)
            else:
                # Also handle cases where date and time are separated by space
                parts = match.split()
                cleaned_match = next((p for p in parts if re.match(r'\d{1,2}[/-]\d{1,2}[/-]\d{2,4}', p)), match)
            
            dt = dateparser.parse(
                cleaned_match,
                settings={
                    "PREFER_DAY_OF_MONTH": "first",
                    "DATE_ORDER": "DMY",
                    "PREFER_LOCALE_DATE_ORDER": True,
                },
            )
            if dt:
                today = dateparser.parse("today").date()
                parsed_date = dt.date()
                if (today.year - 10) <= parsed_date.year <= (today.year + 1):
                    date_candidates.append({
                        "date": parsed_date.isoformat(),
                        "raw_text": match,
                        "line": line,
                        "line_number": idx
                    })
    
    # Extract merchant candidates
    merchant_candidates = []
    for idx, line in enumerate(lines[:30]):  # Top 30 lines
        raw = line.strip()
        if not raw or not _is_probably_merchant(raw):
            continue
        cleaned = _clean_merchant_name(raw)
        if len(cleaned) >= 3:
            merchant_candidates.append({
                "merchant": cleaned,
                "raw_text": raw,
                "line_number": idx
            })
    
    # Sort candidates by relevance (best first)
    # Amounts: sort by amount value (larger = more likely to be total)
    all_amounts.sort(key=lambda x: x["amount"], reverse=True)
    
    # Date candidates: sort by line number (earlier = more likely)
    date_candidates.sort(key=lambda x: x["line_number"])
    
    # Merchant candidates: sort by line number (earlier = more likely)
    merchant_candidates.sort(key=lambda x: x["line_number"])
    
    # Build complete JSON structure with extraction hints
    json_data = {
        "raw_text": full_text,
        "lines": lines,
        "line_count": len(lines),
        "amounts": all_amounts,
        "date_candidates": date_candidates,
        "merchant_candidates": merchant_candidates,
        "metadata": {
            "extraction_method": "docling_ocr",
            "total_lines": len(lines),
            "total_amounts_found": len(all_amounts),
            "total_dates_found": len(date_candidates),
            "total_merchants_found": len(merchant_candidates)
        },
        "extraction_hints": _get_extraction_hints(),
        "quick_access": {
            "best_date": date_candidates[0]["date"] if date_candidates else None,
            "best_merchant": merchant_candidates[0]["merchant"] if merchant_candidates else None,
            "best_amount": all_amounts[0] if all_amounts else None,
            "most_common_currency": _get_most_common_currency(all_amounts) if all_amounts else None
        }
    }
    
    return json_data

def _get_most_common_currency(amounts: List[Dict[str, Any]]) -> Optional[str]:
    """Get the most frequently occurring currency from amounts"""
    if not amounts:
        return None
    currency_counts = {}
    for amt in amounts:
        cur = amt.get("currency")
        if cur:
            currency_counts[cur] = currency_counts.get(cur, 0) + 1
    if currency_counts:
        return max(currency_counts.items(), key=lambda kv: kv[1])[0]
    return None

# ---------- Public API ----------

def extract_from_json(ocr_json: Dict[str, Any], preferred_currency: Optional[str] = None) -> Dict[str, Any]:
    """
    Extract structured fields from OCR JSON using hints and best practices.
    
    This function demonstrates how to extract important information from the JSON structure.
    """
    hints = ocr_json.get("extraction_hints", {})
    quick_access = ocr_json.get("quick_access", {})
    
    # Extract date (using hints)
    date = None
    date_candidates = ocr_json.get("date_candidates", [])
    if date_candidates:
        # Use first candidate (already sorted by line_number, best first)
        date = date_candidates[0].get("date")
    
    # Extract merchant (using hints)
    merchant = None
    merchant_candidates = ocr_json.get("merchant_candidates", [])
    if merchant_candidates:
        # Prefer candidates from top of receipt (line_number 0-5)
        top_merchants = [m for m in merchant_candidates if m.get("line_number", 999) < 6]
        if top_merchants:
            merchant = top_merchants[0].get("merchant")
        else:
            merchant = merchant_candidates[0].get("merchant")
    
    # Extract amount (using hints)
    total_amount = None
    detected_currency = None
    amounts = ocr_json.get("amounts", [])
    if amounts:
        # Filter amounts near "total" keywords
        lines = ocr_json.get("lines", [])
        total_keywords = ["total", "grand total", "amount due", "net amount", "bill amount"]
        
        best_amount = None
        best_score = 0
        
        for amt_data in amounts:
            line_num = amt_data.get("line_number", 999)
            if line_num < len(lines):
                line_text = lines[line_num].lower()
                score = 0
                
                # Check if line contains total keywords
                if any(kw in line_text for kw in total_keywords):
                    score += 50
                
                # Check for currency indicator
                if amt_data.get("currency"):
                    score += 20
                
                # Check for decimal places
                amt = amt_data.get("amount", 0)
                if amt % 1 != 0:  # Has decimal places
                    score += 10
                
                # Reasonable amount range
                if 0.01 <= amt <= 10_000_000:
                    score += 10
                elif amt > 10_000_000:
                    score -= 50  # Penalty for huge amounts (likely balance)
                
                if score > best_score:
                    best_score = score
                    best_amount = amt_data
        
        if best_amount:
            total_amount = best_amount.get("amount")
            detected_currency = best_amount.get("currency")
        elif amounts:
            # Fallback to largest reasonable amount
            reasonable_amounts = [a for a in amounts if 0.01 <= a.get("amount", 0) <= 10_000_000]
            if reasonable_amounts:
                best_amount = max(reasonable_amounts, key=lambda x: x.get("amount", 0))
                total_amount = best_amount.get("amount")
                detected_currency = best_amount.get("currency")
    
    # Determine currency (using hints)
    if preferred_currency:
        currency = preferred_currency.upper().strip()
        supported_currencies = ["PKR", "USD", "EUR", "GBP", "AED", "SAR", "INR"]
        if currency not in supported_currencies:
            currency = detected_currency or quick_access.get("most_common_currency") or "PKR"
    else:
        currency = detected_currency or quick_access.get("most_common_currency") or "PKR"
    
    # Extract category (using hints)
    category = _classify_category(merchant, ocr_json.get("raw_text", ""))
    
    return {
        "date": date,
        "merchant": merchant,
        "total_amount": total_amount,
        "currency": currency,
        "category": category,
        "extraction_notes": {
            "date_source": date_candidates[0] if date_candidates else None,
            "merchant_source": merchant_candidates[0] if merchant_candidates else None,
            "amount_source": best_amount if amounts else None,
            "currency_source": detected_currency or "default",
        }
    }

def parse_structured(full_text: str, preferred_currency: Optional[str] = None):
    # Preserve line breaks; normalize only spaces/tabs inside lines
    full_text = full_text.replace('\r\n', '\n').replace('\r', '\n')

    raw_lines = full_text.split('\n')
    lines = []
    for ln in raw_lines:
        # collapse spaces/tabs inside the line
        ln = re.sub(r'[ \t]+', ' ', ln).strip()
        if not ln or len(ln) < 2:  # Skip very short lines
            continue
        # split table-style OCR into smaller segments too
        segments = [seg.strip() for seg in ln.split("|") if seg.strip()]
        if len(segments) > 1:
            lines.extend(segments)
        else:
            lines.append(ln)
    
    # If we have very few lines, try splitting by tabs or multiple spaces
    if len(lines) < 5:
        expanded_lines = []
        for ln in lines:
            parts = re.split(r'\t+|\s{3,}', ln)
            expanded_lines.extend([p.strip() for p in parts if p.strip()])
        if expanded_lines:
            lines = expanded_lines

    # Extract structured data
    date = _extract_date(lines)
    merchant = _extract_merchant(lines)
    total, detected_currency = _extract_total(lines)
    category = _classify_category(merchant, full_text)

    # Use preferred currency if provided (100% accuracy requirement)
    # Only override if no currency was detected or if user has a preference
    if preferred_currency:
        # Normalize preferred currency
        preferred_currency = preferred_currency.upper().strip()
        # Validate it's a supported currency
        supported_currencies = ["PKR", "USD", "EUR", "GBP", "AED", "SAR", "INR"]
        if preferred_currency in supported_currencies:
            currency = preferred_currency
        else:
            # Fallback to detected currency if preferred is invalid
            currency = detected_currency or "PKR"
    else:
        # Use detected currency or default to PKR
        currency = detected_currency or "PKR"

    # Convert OCR text to JSON
    ocr_json = ocr_text_to_json(full_text)
    
    # Also provide extraction example using the helper function
    # (This shows how to extract from JSON - can be used for validation or alternative extraction)
    json_extraction = extract_from_json(ocr_json, preferred_currency)

    return {
        "date": date,
        "merchant": merchant,
        "total_amount": total,
        "currency": currency,
        "category": category,
        "ocr_json": ocr_json,  # Complete JSON structure with hints
        "extraction_from_json": json_extraction,  # Example extraction using JSON hints
    }