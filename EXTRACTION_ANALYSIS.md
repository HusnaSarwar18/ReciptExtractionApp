# Receipt Extraction Accuracy Analysis

## Issues Found by Comparing Raw OCR Text vs Extracted Data

### 🔴 **Receipt 1: French Restaurant (scaled_1000127028.jpg)**

**Raw Text Analysis:**
- Line 1: `## 51 QUAI DE UALMY-75010 PARIS TEL:01.42.49.03.21` (Restaurant address)
- Line 4: `1SOUPEDU JOUR` (Menu item, NOT merchant name)
- Line 19-20: `24.70` / `24.70` (TTC = Total including tax)
- Line 21: `UENDREDI26-09-2008 17:03:45 Cle 11-Serv.:10-CAISSE1-NOTE 010151/1` (Date + Receipt number)

**Extracted Data (WRONG):**
- ❌ Merchant: `1 SOUPEDU JOUR` - **INCORRECT** (This is a menu item, not merchant)
- ❌ Total: `10151.00 PKR` - **INCORRECT** (This is the receipt number "010151/1", not the total)
- ❌ Date: Missing - **INCORRECT** (Should be `2008-09-26`)
- ✅ Category: `RESTAURANT` - Correct

**Correct Values Should Be:**
- ✅ Merchant: `51 QUAI DE UALMY` or `SARLDLN&CO` (from line 22)
- ✅ Total: `24.70` (EUR, not PKR)
- ✅ Date: `2008-09-26`

**Root Causes:**
1. Merchant extraction picked up a menu item instead of the restaurant name/address
2. Amount extraction confused receipt number "010151/1" with the total amount
3. Date extraction failed on "UENDREDI26-09-2008" format (day name + date without space)

---

### 🟡 **Receipt 2: American Restaurant (DEIEY'S)**

**Raw Text Analysis:**
- Line 0: `Thaik You and Come Again! 57 South Main Moab,UT 84532` (Restaurant name/address)
- Line 2: `04/22/2022` (Date)
- Line 26-28: `65.34` / `65.34` (Total)
- Line 32: `DEIEY'S RESTAURANT & BAR` (Merchant name)

**Extracted Data:**
- ✅ Merchant: Should be `DEIEY'S RESTAURANT & BAR` or `Thaik You and Come Again`
- ✅ Total: `65.34` (USD)
- ✅ Date: `2022-04-22`
- ✅ Category: `RESTAURANT`

**Status:** This receipt appears to be extracted correctly (not shown in images, but raw text suggests it should work)

---

### 🔴 **Receipt 3: CHILLIE (Chilliestakeanays Ltd)**

**Raw Text Analysis:**
- Line 0: `## CHILLIESTAKEANAYS LTD` (Full merchant name)
- Line 3: `DatE:10/14/20223:39FM` (Date: 10/14/2022, but OCR error "20223" instead of "2022")
- Line 13: `38,000` (Total)
- Items: Chicken pie, Croissant, Begoya (food items)

**Extracted Data (PARTIALLY WRONG):**
- ⚠️ Merchant: `CHILLIE` - **TRUNCATED** (Should be `CHILLIESTAKEANAYS LTD` or at least `CHILLIESTAKEANAYS`)
- ✅ Total: `38000.00` - Correct
- ❌ Date: Missing - **INCORRECT** (Should be `2022-10-14`)
- ❌ Category: `SERVICES` - **INCORRECT** (Should be `RESTAURANT` based on food items)

**Root Causes:**
1. Merchant name cleaning is too aggressive, truncating to first word
2. Date extraction failed due to OCR error "20223" instead of "2022" (needs better date parsing)
3. Category classification didn't recognize food items (chicken pie, croissant) as restaurant indicators

---

### 🔴 **Receipt 4: LOSEE (Shopping Store)**

**Raw Text Analysis:**
- Line 1: `5940 L0SEE RD` (Address with OCR error: "L0SEE" = "LOSEE")
- Line 11: `8.375 %` (Tax rate percentage, NOT total)
- Line 22, 27: `08/12/21` (Date: December 8, 2021)
- Line 37-38: `35.36` / `35.36` (Actual total)

**Extracted Data (WRONG):**
- ✅ Merchant: `LOSEE` - Correct (OCR error handled)
- ❌ Total: `8375.00` - **INCORRECT** (This is "8.375 %" tax rate, not the total!)
- ✅ Date: `2021-12-08` - Correct
- ✅ Category: `SHOPPING` - Correct

**Root Causes:**
1. Amount extraction picked up "8.375" from tax percentage line instead of actual total "35.36"
2. The scoring system gave too much weight to larger numbers without checking context (percentage vs amount)

---

## Summary of Critical Issues

### 1. **Amount Extraction Issues**
- ❌ Picking up receipt numbers instead of totals (Receipt 1: "010151/1" → 10151.00)
- ❌ Picking up tax percentages instead of totals (Receipt 4: "8.375 %" → 8375.00)
- ✅ Should prioritize amounts near "TOTAL" keywords more strictly
- ✅ Should penalize amounts that are clearly percentages or receipt numbers

### 2. **Merchant Extraction Issues**
- ❌ Picking up menu items instead of merchant names (Receipt 1: "1SOUPEDU JOUR")
- ⚠️ Truncating merchant names too aggressively (Receipt 3: "CHILLIESTAKEANAYS LTD" → "CHILLIE")
- ✅ Should better distinguish between items and merchant names
- ✅ Should preserve full merchant names when they contain business indicators (LTD, CO, etc.)

### 3. **Date Extraction Issues**
- ❌ Missing dates with day names attached (Receipt 1: "UENDREDI26-09-2008")
- ❌ Missing dates with OCR errors in year (Receipt 3: "20223" instead of "2022")
- ✅ Should handle dates with day names (Monday, Tuesday, etc.)
- ✅ Should be more tolerant of OCR errors in dates

### 4. **Category Classification Issues**
- ❌ Misclassifying restaurants as services (Receipt 3: food items → should be RESTAURANT)
- ✅ Should better analyze item names for category hints

---

## Recommended Fixes

### Priority 1: Amount Extraction
1. **Add percentage detection**: Penalize amounts that appear with "%" symbol
2. **Add receipt number detection**: Penalize amounts that look like receipt/invoice numbers (e.g., "010151/1")
3. **Stricter "TOTAL" proximity**: Only consider amounts within 2 lines of "TOTAL" keyword
4. **Context checking**: Verify amount is not part of a percentage, ratio, or ID number

### Priority 2: Merchant Extraction
1. **Item vs Merchant detection**: Skip lines that start with quantities (e.g., "1SOUPEDU", "2COUUERT")
2. **Preserve business names**: Don't truncate when business indicators (LTD, CO, INC) are present
3. **Address filtering**: Better detection of address lines vs merchant names

### Priority 3: Date Extraction
1. **Day name handling**: Parse dates with day names (Monday, Tuesday, etc.)
2. **OCR error tolerance**: Handle common OCR errors in dates (e.g., "20223" → "2022")
3. **Multiple date formats**: Support more date formats found in receipts

### Priority 4: Category Classification
1. **Item-based classification**: Analyze item names, not just merchant name
2. **Food item detection**: Recognize food items (chicken, croissant, etc.) as restaurant indicators

