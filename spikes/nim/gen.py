import random, sys
seed, n = int(sys.argv[1]), int(sys.argv[2])
r = random.Random(seed)
titles = ["Intro", "Song two", "Ünïcödé ♫", "日本語", "a\\b", "", "x" * 300, "<b>&amp;</b>", "emoji 🎧"]
nums = ["0", "1", "-1", "7", "9223372036854775807", "-9223372036854775808", "99999999999999999999", "abc", "", "60000", "1.5"]
def event():
    k = r.choice(["add", "add", "play", "pause", "next", "tick", "tick", "tick", "junk", ""])
    if k == "add": return "add\t" + r.choice(titles)
    if k in ("play", "tick"): return k + "\t" + r.choice(nums)
    return k
for _ in range(n): print(event())
