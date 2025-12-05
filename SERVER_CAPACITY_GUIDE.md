# Server Capacity Guide: How to Determine Optimal Concurrency

## Overview

The app now includes **automatic server capacity detection** that adjusts the number of parallel receipts processed based on server performance. This guide explains how the system works and how to manually test your server's capacity.

## 🎯 Automatic Capacity Detection (Already Implemented)

The app automatically monitors and adjusts concurrency based on:

### Metrics Tracked:
1. **Processing Time**: Average time to process each receipt
2. **Success Rate**: Percentage of successful operations
3. **Error Rate**: Number of consecutive failures

### Auto-Adjustment Rules:

**Increases Concurrency When:**
- Average processing time < 3 seconds
- Success rate > 95%
- Current concurrency < 5

**Decreases Concurrency When:**
- Average processing time > 8 seconds
- Success rate < 85%
- 3+ consecutive errors occur

### How to Monitor:

1. **In-App Display**: When processing receipts, you'll see a yellow info box showing:
   - Current concurrency level (e.g., "Server Capacity: 3 parallel")
   - Average processing time
   - Success rate percentage

2. **Console Logs**: Check your Flutter/Dart console for messages like:
   ```
   [Server Capacity] Increased concurrency to 4 (avg: 2.5s, success: 98%)
   [Server Capacity] Reduced concurrency to 2 (avg: 9.2s, success: 82%)
   ```

## 🔍 Manual Testing Methods

### Method 1: Gradual Load Testing

1. **Start with 1 concurrent** (modify `_maxConcurrent = 1` in `receipt_page.dart`)
2. Upload 5-10 receipts
3. Monitor processing times and errors
4. If successful, increase to 2, then 3, etc.
5. Find the point where errors start occurring or processing slows significantly

### Method 2: Server Resource Monitoring

Monitor your server's resources while processing:

#### On Windows:
```powershell
# Monitor CPU and Memory
tasklist /FI "IMAGENAME eq python.exe" /FO TABLE
```

#### On Linux/Mac:
```bash
# Monitor CPU and Memory usage
top -p $(pgrep -f uvicorn)
# OR
htop
```

#### Key Metrics to Watch:
- **CPU Usage**: Should stay below 80-90% under load
- **Memory (RAM)**: Each docling process uses ~500MB+ RAM
- **Network I/O**: Check upload/download speeds

### Method 3: Server Log Analysis

Check your FastAPI server logs for:
- Response times
- Error rates
- Timeout errors
- Memory errors

```bash
# If using uvicorn with logging
uvicorn app.main:app --host 0.0.0.0 --port 8000 --log-level info
```

Look for patterns like:
- `ERROR` messages increasing with higher concurrency
- Response times getting slower
- `Timeout` errors
- `MemoryError` or `OutOfMemory` errors

### Method 4: Network Bandwidth Test

Your server's upload/download bandwidth affects capacity:

```bash
# Test upload speed (on server)
# Use tools like speedtest-cli or check your ISP limits
```

If upload bandwidth is limited, lower concurrency (1-2).
If you have good bandwidth, you can try higher (3-5).

## 📊 Interpreting Results

### Good Performance Indicators:
- ✅ Processing time: 2-5 seconds per receipt
- ✅ Success rate: > 95%
- ✅ No timeout errors
- ✅ Server CPU: < 80%
- ✅ Server Memory: Stable

### Warning Signs (Reduce Concurrency):
- ⚠️ Processing time: > 8 seconds
- ⚠️ Success rate: < 85%
- ⚠️ Timeout errors appearing
- ⚠️ Server CPU: > 90%
- ⚠️ Server Memory: Increasing/leaking

### Critical Issues (Reduce to 1):
- ❌ Multiple timeout errors
- ❌ Memory errors
- ❌ Server crashes
- ❌ Success rate: < 70%

## 🔧 Manual Configuration

If you want to manually set concurrency instead of auto-adjustment:

1. Open `lib/pages/receipt_page.dart`
2. Find line: `int _maxConcurrent = 3;`
3. Change to your desired value:
   - `1` = Very safe, sequential processing
   - `2` = Conservative, good for low-end servers
   - `3` = Default, balanced
   - `4-5` = For powerful servers with good bandwidth
   - `>5` = Not recommended without extensive testing

4. Optionally disable auto-adjustment by commenting out:
   ```dart
   // _adjustConcurrencyBasedOnPerformance();
   ```

## 🖥️ Server-Side Considerations

### For Local Development (Your PC):
- **Typical Capacity**: 2-3 concurrent
- **Factors**: CPU cores, RAM (8GB+ recommended), single docling process

### For Production Servers:
- **With Multiple Workers**: Higher capacity (4-5)
- **Single Worker**: Lower capacity (2-3)
- **Cloud Hosting**: Check provider limits (CPU, RAM, bandwidth)

### Using Gunicorn with Multiple Workers:
```bash
# This allows more concurrent requests
gunicorn -k uvicorn.workers.UvicornWorker -w 2 app.main:app -b 0.0.0.0:8000
```
Each worker can handle multiple concurrent requests, so total capacity = workers × concurrency

## 📈 Recommended Starting Points

| Server Type | Initial Concurrency | Notes |
|------------|---------------------|-------|
| Local PC (4+ cores, 8GB+ RAM) | 3 | Good starting point |
| Local PC (2 cores, 4GB RAM) | 2 | Conservative |
| Cloud (2 vCPU, 4GB RAM) | 2-3 | Depends on provider |
| Cloud (4+ vCPU, 8GB+ RAM) | 3-4 | Can test higher |
| Production with load balancer | 4-5 | With proper monitoring |

## 🎛️ Current Configuration

The app is currently configured with:
- **Initial Concurrency**: 3
- **Auto-Adjustment**: Enabled
- **Max Concurrency**: 5 (auto-adjustment won't exceed this)
- **Min Concurrency**: 1 (auto-adjustment won't go below this)
- **Performance Window**: Last 20 operations
- **Adjustment Threshold**: Needs 5+ samples before adjusting

## 💡 Tips

1. **Start Conservative**: Begin with lower concurrency and let auto-adjustment increase it
2. **Monitor Logs**: Watch console output for capacity adjustments
3. **Test Real Scenarios**: Use actual receipt images, not just test data
4. **Consider Peak Times**: Test during normal usage, not just idle times
5. **Network Matters**: If on mobile network or slow WiFi, lower concurrency helps
6. **Server Resources**: More RAM/CPU = higher potential concurrency

## 🐛 Troubleshooting

### Too Many Errors:
- Reduce `_maxConcurrent` to 1 or 2
- Check server logs for specific errors
- Verify server has enough resources

### Slow Processing:
- Check network speed
- Monitor server CPU/RAM
- Consider reducing concurrency if server is overloaded

### Auto-Adjustment Not Working:
- Ensure you've processed at least 5 receipts
- Check console for error messages
- Verify the code updates are in place

---

**Remember**: The automatic system will learn and adjust over time. Start with the default (3) and let it optimize based on your server's actual performance!

