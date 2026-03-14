# How to Reply in a Slack Thread

## ⚠️ Important: You Must Reply in the Thread!

The bridge only captures replies that are **in the thread** of the question message, not replies in the main channel.

---

## ✅ Correct Way to Reply

### On Desktop/Web:

1. **Find the question message** from the bot in #opencode
2. **Hover over the message**
3. **Click the speech bubble icon** (💬) that appears on the right
   - OR click "Reply in thread" 
4. **The thread panel opens on the right side**
5. **Type your answer** in the thread panel
6. **Press Enter** to send

### On Mobile:

1. **Find the question message** from the bot
2. **Tap and hold the message**
3. **Select "Reply in thread"** from the menu
4. **Type your answer** in the reply field
5. **Tap Send**

---

## ❌ Wrong Way (What You Did)

**Don't** reply by typing a new message in the main channel:

```
#opencode (main channel)
├── 🤖 Question from bot
├── Your reply: "YES"  ← WRONG - this is a new message, not a thread reply
```

This creates a new message instead of a reply.

---

## ✅ Right Way

**Do** reply in the thread:

```
#opencode (main channel)
└── 🤖 Question from bot
    └── Your reply: "YES"  ← CORRECT - this is a thread reply
```

The thread reply will have an indent and show under the original message.

---

## 🧪 How to Test

1. **Start the bridge:**
   ```bash
   bun src/bridge.ts
   ```

2. **Send a test question:**
   ```bash
   # In another terminal
   bun run test:manual
   ```

3. **Go to Slack #opencode channel**

4. **Find the bot's question message** (should be the latest message)

5. **Click the speech bubble icon (💬)** or hover and click "Reply in thread"

6. **In the thread panel that opens, type:** `YES`

7. **Press Enter**

8. **Watch the terminal** - it should show:
   ```
   ✓ Reply received for question <id>
   ```

9. **The curl command should unblock** and show your reply

---

## 🔍 Visual Indicators

### Main Channel Message (Wrong):
```
[timestamp] Your Name
YES
```

### Thread Reply (Correct):
```
[timestamp] Your Name (in thread)
YES
```

When viewing the main channel, threaded replies show a small indicator like "1 reply" under the original message.

---

## 🐛 Troubleshooting

### "I replied in the thread but nothing happened"

Check the bridge terminal for logs:

```bash
# Should see this when you reply:
✓ Reply received for question 38f0c9f9-5ec5-4435-a4f0-da0b80016e42
```

If you **don't** see this log:
1. Socket Mode might not be working
2. Check bridge shows: `✓ Connected to Slack via Socket Mode`
3. Try restarting the bridge

### "I don't see the thread button"

- **Desktop**: Hover over the message - the 💬 icon appears on the right
- **Mobile**: Long-press the message → "Reply in thread"
- Make sure you're looking at the bot's message, not your own

### "The thread panel won't open"

- Try clicking directly on the message text
- Or use keyboard: press 'T' while hovering over the message
- Or right-click the message → "Reply in thread"

---

## 📱 Quick Reference

| Platform | How to Reply in Thread |
|----------|----------------------|
| **Desktop** | Hover → Click 💬 icon → Type in thread panel |
| **Web** | Hover → Click "Reply in thread" → Type in thread panel |
| **Mobile** | Long-press → "Reply in thread" → Type in reply field |
| **Keyboard** | Hover message → Press 'T' → Type in thread panel |

---

## ✅ Success Indicators

When you reply correctly:

1. **In Slack**: Your reply appears indented under the bot's message
2. **In Terminal**: Bridge logs `✓ Reply received for question <id>`
3. **Test script**: curl command unblocks and shows your answer
4. **Main channel**: Message shows "1 reply" indicator

---

**Try again with thread replies!** 🚀
