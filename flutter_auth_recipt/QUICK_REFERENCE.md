# Quick Reference Card 🚀

## One-Command Build

```bash
cd D:\Husna\flutter_auth_recipt
flutter build apk --release
```

**Output**: `build/app/outputs/flutter-apk/app-release.apk`

---

## Common Commands

```bash
# Run on device
flutter run

# Run in release mode (faster)
flutter run --release

# Get dependencies
flutter pub get

# Clean build
flutter clean

# Check for issues
flutter analyze

# Check environment
flutter doctor
```

---

## New Features Quick Access

### 1. Currency Selection
📍 **Where**: Edit Receipt page  
🎯 **How**: Tap Currency dropdown → Select from 11 currencies  
✨ **Benefit**: No more typos, accurate currency  

### 2. Search Receipts
📍 **Where**: Saved Receipts page (top)  
🎯 **How**: Type merchant, category, date, or amount  
✨ **Benefit**: Find receipts in seconds  

### 3. Category Filter
📍 **Where**: Saved Receipts page (purple card)  
🎯 **How**: Tap dropdown → Select emoji category  
✨ **Benefit**: Visual quick filtering  

### 4. Analytics
📍 **Where**: Analytics tab (3rd tab)  
🎯 **How**: View charts and insights  
✨ **Benefit**: Understand spending patterns  

### 5. Settings
📍 **Where**: Home tab → Settings icon  
🎯 **How**: Change theme, currency, preferences  
✨ **Benefit**: Customize your experience  

---

## Tabs Overview

```
┌─────────────────────────────────┐
│  🏠 Home  |  💾 Saved  |  📊 Analytics  |  📤 Upload  │
└─────────────────────────────────┘
```

1. **Home** 🏠
   - Greeting message
   - Quick stats
   - Add receipt button
   - Settings access

2. **Saved** 💾
   - Search bar
   - Category filter
   - All receipts list
   - Edit/Delete options

3. **Analytics** 📊
   - Pie chart
   - Line graph
   - Top merchants
   - Category breakdown

4. **Upload** 📤
   - Scan/Upload button
   - Camera or gallery
   - Quick receipt capture

---

## Keyboard Shortcuts

| Action | Shortcut |
|--------|----------|
| Open search | Tap search bar |
| Clear search | Tap ✕ |
| Clear filters | Tap 🗑️ icon |
| Refresh list | Pull down |

---

## File Locations

```
Important Files:
- APK: build/app/outputs/flutter-apk/app-release.apk
- Source: lib/
- Assets: assets/
- Docs: *.md files in root
```

---

## Troubleshooting

### Build fails?
```bash
flutter clean
flutter pub get
flutter build apk --release
```

### App crashes?
```bash
flutter run
# Check console for errors
```

### Changes not showing?
```bash
flutter clean
flutter pub get
flutter run
```

---

## Testing Checklist

- [ ] Upload receipt
- [ ] Edit currency
- [ ] Search receipts
- [ ] Filter by category
- [ ] View analytics
- [ ] Change theme
- [ ] Check settings

---

## Support Files

1. 📘 **Setup**: QUICK_START_GUIDE.md
2. 📗 **Features**: LATEST_UPDATES.md
3. 📕 **Visual**: FEATURE_SHOWCASE.md
4. 📙 **Build**: BUILD_INSTRUCTIONS.md
5. 📓 **Test**: TESTING_CHECKLIST.md

---

## Version Info

**Current Version**: 1.0.2  
**Build Status**: ✅ Ready  
**Last Updated**: 2025-10-30  

---

## Quick Stats

✅ **8** Major Features  
✅ **4** New Pages  
✅ **3** Enhanced Pages  
✅ **11** Currencies Supported  
✅ **19** Categories with Emojis  
✅ **5** Search Fields  

---

## Pro Tips 💡

1. **Search before scrolling** - Faster to find
2. **Check currency after upload** - OCR isn't perfect
3. **Use category filter** - Organize receipts
4. **View analytics weekly** - Track spending
5. **Change theme** - Dark mode saves battery

---

## Success! 🎉

Your app has:
- ✅ Professional UI
- ✅ Search functionality
- ✅ Currency selection
- ✅ Analytics insights
- ✅ Complete settings
- ✅ Emoji categories

**Build Command**:
```bash
flutter build apk --release
```

**Enjoy!** 🚀
