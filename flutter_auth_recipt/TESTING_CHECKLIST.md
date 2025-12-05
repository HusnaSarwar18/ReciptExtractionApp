# Testing Checklist for Receipt Parser App

## Pre-Testing Setup

- [ ] Run `flutter pub get` successfully
- [ ] No compilation errors
- [ ] App builds successfully (`flutter run`)

## 🎓 Onboarding Flow

### First Launch:
- [ ] Onboarding shows automatically on first launch
- [ ] Can view all 3 onboarding screens
- [ ] Page indicators work correctly (dots show current page)
- [ ] "Skip" button navigates to login
- [ ] "Next" button advances to next screen
- [ ] "Get Started" button shows on last screen
- [ ] "Get Started" navigates to login

### Subsequent Launches:
- [ ] Onboarding does NOT show on second launch
- [ ] Goes directly to login/home (based on auth state)

## 🔐 Authentication

### Login Page:
- [ ] Can enter email and password
- [ ] Password visibility toggle works
- [ ] "Forgot Password?" button appears
- [ ] Forgot password dialog opens
- [ ] Can enter email in forgot password dialog
- [ ] "Cancel" button closes dialog
- [ ] "Send Reset Link" sends email successfully
- [ ] Success message appears (green snackbar with checkmark)
- [ ] Error message appears for invalid email (red snackbar)
- [ ] "Sign In" button works
- [ ] Google Sign In button works
- [ ] "Sign Up" link navigates to signup page
- [ ] Error messages display properly

### Signup Page:
- [ ] Can create new account
- [ ] Password visibility toggles work
- [ ] Password confirmation matches
- [ ] Error messages display
- [ ] "Sign In" link returns to login

## 🏠 Home Tab

### Header:
- [ ] Greeting changes based on time:
  - [ ] "Good Morning" before 12 PM
  - [ ] "Good Afternoon" 12-5 PM
  - [ ] "Good Evening" after 5 PM
- [ ] User's name displays (from Firebase or email)
- [ ] Settings icon is visible and clickable
- [ ] Theme toggle icon is visible and works
- [ ] Sign out icon is visible and works

### Content:
- [ ] Welcome card displays
- [ ] Action buttons work:
  - [ ] "Add Receipt" navigates to receipt page
  - [ ] "Saved Receipts" switches to Saved tab

## 💾 Saved Receipts Tab

### List View:
- [ ] Receipts display correctly
- [ ] Category colors show properly
- [ ] Category icons are correct
- [ ] Summary cards show totals:
  - [ ] Today's spending
  - [ ] This month's spending
  - [ ] Category totals
- [ ] Filter dropdown works
- [ ] Can select different categories
- [ ] Receipts filter by category correctly
- [ ] Edit button opens edit page
- [ ] Delete button shows confirmation
- [ ] Delete confirmation works
- [ ] Pull-to-refresh works

### Empty State:
- [ ] Shows when no receipts exist
- [ ] "Add a Receipt" button works

## 📊 Analytics Tab (NEW!)

### Period Selection:
- [ ] Period dropdown is accessible
- [ ] Can select "This Week"
- [ ] Can select "This Month"
- [ ] Can select "Last 3 Months"
- [ ] Can select "This Year"
- [ ] Data updates when period changes

### Overview Card:
- [ ] Total spending displays correctly
- [ ] Receipt count is accurate
- [ ] Period name shows correctly

### Quick Stats:
- [ ] Average amount calculates correctly
- [ ] Highest receipt shows correct amount
- [ ] Categories count is accurate

### Pie Chart:
- [ ] Chart renders without errors
- [ ] Percentages are correct
- [ ] Colors match categories
- [ ] Legend shows all categories
- [ ] Can see all slices

### Line Chart:
- [ ] Chart renders without errors
- [ ] X-axis shows dates
- [ ] Y-axis shows amounts
- [ ] Line follows spending trend
- [ ] Area under line is shaded

### Top Merchants:
- [ ] Shows top 5 merchants
- [ ] Amounts are correct
- [ ] Sorted by spending (highest first)

### Category Breakdown:
- [ ] All categories listed
- [ ] Icons display correctly
- [ ] Colors match category
- [ ] Receipt counts are accurate
- [ ] Amounts are correct
- [ ] Percentages add up to ~100%

### Empty State:
- [ ] Shows when no receipts exist
- [ ] Message is clear

## 📤 Upload Tab

### Upload Interface:
- [ ] "Scan/Upload" button is visible
- [ ] Source selection dialog appears:
  - [ ] "Take Photo" option works
  - [ ] "Choose from Gallery" option works
  - [ ] "Cancel" button closes dialog
- [ ] Camera opens (if "Take Photo")
- [ ] Gallery opens (if "Choose from Gallery")
- [ ] Can select multiple images from gallery
- [ ] Progress indicator shows during upload
- [ ] Progress percentage updates
- [ ] Success message appears
- [ ] Review dialog shows extracted data
- [ ] Can navigate to edit extracted receipt
- [ ] Error messages display properly

## ⚙️ Settings Page (NEW!)

### Navigation:
- [ ] Can access from Home tab settings icon
- [ ] Back button returns to Home

### Profile Header:
- [ ] User photo displays (if available)
- [ ] User name displays
- [ ] User email displays

### Appearance Section:
- [ ] Theme option is visible
- [ ] Clicking theme opens dialog
- [ ] Can select "Light" theme
- [ ] Can select "Dark" theme
- [ ] Can select "System" theme
- [ ] Theme changes immediately
- [ ] Selected theme is highlighted
- [ ] Dialog closes after selection

### Account Section:
- [ ] Email displays correctly
- [ ] "Change Password" button is visible
- [ ] Change password dialog works
- [ ] "Delete Account" button is visible (red)
- [ ] Delete account confirmation works

### Preferences Section:
- [ ] Default currency displays
- [ ] Currency dialog opens
- [ ] Can select different currencies:
  - [ ] PKR, USD, EUR, GBP, AED, SAR, INR
- [ ] Selected currency is highlighted
- [ ] Image quality slider works
- [ ] Percentage updates as you slide
- [ ] Value saves when clicking "Save"

### Data & Privacy Section:
- [ ] "Export All Data" button visible
- [ ] "Clear Cache" button visible
- [ ] Clear cache confirmation works

### Backup & Sync Section:
- [ ] Auto-sync toggle works
- [ ] Toggle state persists
- [ ] "Sync Now" button visible
- [ ] Sync message appears when clicked

### Notifications Section:
- [ ] Notifications toggle works
- [ ] Toggle state persists

### About Section:
- [ ] Version number displays (1.0.0)
- [ ] Privacy Policy link visible
- [ ] Terms of Service link visible

### Sign Out:
- [ ] Sign out button is visible and red
- [ ] Confirmation dialog appears
- [ ] "Cancel" keeps user logged in
- [ ] "Sign Out" signs out successfully

## 📝 Edit Receipt Page

### Form Fields:
- [ ] Date field is editable
- [ ] Merchant field is editable
- [ ] Amount field is editable
- [ ] Currency field is editable
- [ ] Category dropdown works
- [ ] All categories are listed
- [ ] Can select different categories

### Functionality:
- [ ] "Save" button works
- [ ] Data saves to Firestore
- [ ] Success message appears
- [ ] Returns to previous screen
- [ ] Changes reflect in Saved Receipts
- [ ] OCR text is visible and scrollable

## 🎨 Theme Testing

### Light Mode:
- [ ] All pages render correctly
- [ ] Text is readable
- [ ] Colors look good
- [ ] Icons are visible
- [ ] Cards have shadows
- [ ] No visual glitches

### Dark Mode:
- [ ] All pages render correctly
- [ ] Text is readable (white on dark)
- [ ] Colors are appropriate
- [ ] Icons are visible
- [ ] Cards are distinct from background
- [ ] No visual glitches

### Theme Persistence:
- [ ] Selected theme persists after app restart
- [ ] System theme follows device setting

## 📱 Navigation

### Bottom Navigation:
- [ ] All 4 tabs are accessible:
  - [ ] Home
  - [ ] Saved
  - [ ] Analytics
  - [ ] Upload
- [ ] Selected tab is highlighted
- [ ] Icons change when selected
- [ ] Labels are visible
- [ ] Smooth transitions between tabs

### Deep Navigation:
- [ ] Can navigate to Settings from Home
- [ ] Can navigate to Receipt Upload from multiple places
- [ ] Can navigate to Edit Receipt from Saved
- [ ] Back button works on all pages
- [ ] Navigation stack is correct

## 🔄 Data Persistence

### After App Restart:
- [ ] Theme preference is remembered
- [ ] Default currency is remembered
- [ ] Image quality is remembered
- [ ] Auto-sync setting is remembered
- [ ] Notifications setting is remembered
- [ ] Onboarding doesn't show again

### After Sign Out/In:
- [ ] User's receipts load correctly
- [ ] Analytics data is accurate
- [ ] Settings are user-specific

## 📊 Data Accuracy

### Receipt Data:
- [ ] Dates display correctly
- [ ] Merchants display correctly
- [ ] Amounts display correctly
- [ ] Currencies display correctly
- [ ] Categories display correctly

### Analytics Calculations:
- [ ] Total spending is accurate
- [ ] Average is correct (total ÷ count)
- [ ] Highest receipt is correct
- [ ] Category percentages add to 100%
- [ ] Date filtering works correctly

## 🐛 Error Handling

### Network Errors:
- [ ] Clear error message shows
- [ ] Can retry failed operations
- [ ] App doesn't crash

### Invalid Input:
- [ ] Email validation works
- [ ] Password validation works
- [ ] Amount validation works
- [ ] Helpful error messages

### Edge Cases:
- [ ] Empty states show correctly
- [ ] No data scenarios handled
- [ ] Long text truncates properly
- [ ] Large numbers format correctly

## 🚀 Performance

### Load Times:
- [ ] App starts quickly
- [ ] Pages load smoothly
- [ ] No lag when switching tabs
- [ ] Charts render quickly
- [ ] Images load without delay

### Animations:
- [ ] Page transitions are smooth
- [ ] No stuttering or jank
- [ ] Progress indicators animate smoothly

## ✅ Final Checks

### Overall:
- [ ] No crashes during testing
- [ ] No console errors
- [ ] No compilation warnings
- [ ] All features work as expected
- [ ] App looks professional
- [ ] UI is intuitive
- [ ] User experience is smooth

### Documentation:
- [ ] README is accurate
- [ ] QUICK_START_GUIDE is helpful
- [ ] UI_IMPLEMENTATION_GUIDE is complete
- [ ] CHANGES_SUMMARY reflects all changes

## 🎉 Ready for Use!

If all items are checked, your Receipt Parser app is ready with:
- ✨ Beautiful modern UI
- 📊 Analytics and insights
- ⚙️ Complete settings
- 🎓 User onboarding
- 🔐 Password recovery
- 🌓 Dark mode support
- 💾 Data persistence

**Congratulations!** Your app has been successfully enhanced! 🚀

---

## Notes:

- If any item fails, refer to the specific guide:
  - `QUICK_START_GUIDE.md` for setup issues
  - `UI_IMPLEMENTATION_GUIDE.md` for detailed implementations
  - `CHANGES_SUMMARY.md` for what was changed
  
- For bugs or issues:
  1. Check console for errors
  2. Try `flutter clean && flutter pub get`
  3. Clear app data and restart
  4. Review the relevant code section

- For enhancements not yet implemented:
  - See `UI_IMPLEMENTATION_GUIDE.md` sections 4-19
  - Implement based on priority and available time
