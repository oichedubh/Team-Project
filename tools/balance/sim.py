"""Rough pacing check for Gatewarden: a bot that always buys the cheapest
upgrade or power, never clicks, and retries a boss after buying something.
Mirrors game/scripts/game_settings.gd, game_state.gd and battle.gd; if you
change numbers there, change them here too.

Run:  python3 tools/balance/sim.py
Try a change without editing:  python3 tools/balance/sim.py '{"edgrowth": 1.12}'
Prints the minutes of play at which each boss (10, 20, 30) is beaten."""
import sys
CLASSES = {
 "knight": dict(hp=130, power=33, at=3.0, coin=0.0, sig="mighty_swing"),
 "ranger": dict(hp=90, power=18, at=2.4, coin=0.0, sig="hunters_focus"),
 "alchemist": dict(hp=100, power=30, at=3.0, coin=0.2, sig="fire_flask"),
}
POWERS = {
 "mighty_swing": dict(kind="strike", cd=8.0, amount=5.0, per=1.0, wave=5, cost=100, g=1.6),
 "hunters_focus": dict(kind="rush", cd=10.0, amount=3.0, per=0.5, wave=5, cost=100, g=1.6),
 "fire_flask": dict(kind="strike", cd=6.0, amount=3.0, per=0.5, wave=5, cost=100, g=1.6),
 "stone_ward": dict(kind="ward", cd=15.0, amount=3.0, per=0.5, wave=15, cost=1000, g=1.8),
 "lucky_charm": dict(kind="coins", cd=0.0, amount=0.5, per=0.25, wave=25, cost=5000, g=2.0),
}
def run(cls, P):
    c = CLASSES[cls]
    base_at = c["at"] * P["at_scale"]
    base_power = c["power"] * P["power_scale"]
    up = {"power": [P["power_amount"], 10, 1.15], "toughness": [20, 10, 1.15], "speed": [0.95, 50, 1.35]}
    lv = {"power": 0, "toughness": 0, "speed": 0}
    pl = {k: 0 for k in POWERS}
    def grown(b, k): return round((b + up[k][0]*lv[k]) * 1.02**lv[k])
    def hp(): return grown(c["hp"], "toughness")
    def pw(): return grown(base_power, "power")
    def hit(): return max(1, round(pw() * P["skill_dmg"]))
    def at(): return max(0.3, base_at * 0.95**lv["speed"]) / P["skill_speed"]
    def pamt(k): return 0 if pl[k] == 0 else POWERS[k]["amount"] + POWERS[k]["per"]*(pl[k]-1)
    def eh(w): v = 30*1.18**(w-1)*(10 if w%10==0 else 1); return max(1, round(v))
    def ed(w): v = P["edmg"]*P["edgrowth"]**(w-1)*(1.25 if w%10==0 else 1); return max(1, round(v))
    def ec(w): v = 3*1.15**(w-1)*(10 if w%10==0 else 1)*(1+c["coin"]+pamt("lucky_charm")); return max(1, round(v))
    coins = 0; wave = 1; best = 1; t = 0.0; farming = False; retry = 0; bought_since = False
    results = {}
    slots = [c["sig"], "stone_ward", "lucky_charm"]
    def shop():
        nonlocal coins, bought_since
        while True:
            opts = []
            for k in lv:
                if k == "speed" and base_at*0.95**lv[k] <= 0.3: continue
                opts.append((round(up[k][1]*up[k][2]**lv[k]), "u", k))
            for k in slots:
                if best >= POWERS[k]["wave"]:
                    opts.append((round(POWERS[k]["cost"]*POWERS[k]["g"]**pl[k]), "p", k))
            cost, kind, k = min(opts)
            if cost > coins: return
            coins -= cost; bought_since = True
            if kind == "u": lv[k] += 1
            else: pl[k] += 1
    dt = 1/60
    while t < P["max_time"]:
        boss = wave % 10 == 0
        n = 1 if boss else 5
        h = hp(); charge = {}; rush = 0.0; ward = 0.0
        lost = False
        for i in range(n):
            e = eh(wave); ft = 0.0
            ht = at(); et = 1.5
            while True:
                t += dt; ft += dt
                if boss and ft >= 30: lost = True; break
                # powers
                if rush > 0: rush -= dt
                if ward > 0: ward -= dt
                for k in slots:
                    if pl[k] > 0 and POWERS[k]["cd"] > 0:
                        charge[k] = charge.get(k, 0) + dt
                        if charge[k] >= POWERS[k]["cd"]:
                            charge[k] = 0
                            kd = POWERS[k]["kind"]
                            if kd == "strike": e -= round(pw()*pamt(k))
                            elif kd == "rush": rush = pamt(k)
                            elif kd == "ward": ward = pamt(k)
                cur = max(0.15, at()/2) if rush > 0 else at()
                ht -= dt
                if ht <= 0: e -= hit(); ht += cur
                if e <= 0: break
                et -= dt
                if et <= 0:
                    et += 1.5
                    if ward <= 0: h -= ed(wave)
                    if h <= 0: lost = True; break
            if lost: break
            coins += ec(wave); t += 0.5; shop()
        if lost:
            t += 0.5
            if boss: farming = True; retry = wave; bought_since = False
            wave = max(1, wave - 1); shop(); continue
        if boss:
            results[wave] = t/60; farming = False
            if wave >= P["stop_wave"]: break
            wave += 1
        elif farming:
            if bought_since: wave = retry
        else: wave += 1
        best = max(best, wave)
        shop()
    return results
# skill_dmg / skill_speed = Default attack (100% damage, 90% speed).
BASE = dict(at_scale=1.0, power_scale=1.0, power_amount=11, skill_dmg=1.0, skill_speed=0.9,
            edmg=4.0, edgrowth=1.13, max_time=3*3600, stop_wave=30)
if __name__ == "__main__":
    import json
    P = dict(BASE); P.update(json.loads(sys.argv[1]) if len(sys.argv) > 1 else {})
    for cls in CLASSES:
        r = run(cls, P)
        print(cls, {k: round(v, 1) for k, v in r.items()})
