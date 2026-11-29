# Campaign balance

The campaign ends with the Crown Championship at Lantern Summit. A race card groups three of eight runners. Players choose a runner and stake, watch the booked race, call lines in three sections, collect their ticket and appearance fee, then decide whether to improve the club or fund a larger ticket. All tokens stay in the save.

## Playtime target

The design target is a two-hour first championship. Godot's headless campaign test advances the same model clock as the dashboard. The first race lasts 26 seconds. Later races last 40–49 seconds. The simulation models 13 more seconds per heat for choosing a ticket, reviewing the result and visiting club facilities. These interaction times are assumptions and still need observation with first-time players.

| Strategy | Behaviour | Results across 32 career seeds |
| --- | --- | --- |
| Press-first | Prioritise fame upgrades, take the smallest ticket on the favourite and call clear lines while grit lasts | 120–129 heats, median 124. Median race time 92.3 minutes. Allowing for interaction gives about 119 minutes |
| Mixed | Rotate purchase priorities and entries, buy medium tickets and keep grit for strong calls | Projected 114–126 minutes, median 120.1 |
| Passive | Buy large tickets on rotating entries, skip calls and upgrades | Projected 173–191 minutes, median 184.9 |

The first human playtest should record time at each circuit unlock, time between races, the fraction of calls used and which screens prompt questions. Players who leave the game paused or study every form card can take longer. For a shorter career, reduce the fame goals or increase commissions. Adjusting race duration also changes the time players have to read signals.

## Circuit and prestige

Each tour visits four venues in order. Every finish earns four fame plus three for a winning ticket. Press facilities add one per level. The card's optional commission adds two. Fame targets start at 44, increase by six per venue and by ten per tour. Each venue opens a larger runner pool until all eight can appear. Clearing a venue starts a new fame goal and awards a token purse. Clearing a tour unlocks the next prestige tier.

| Venue | Tactical rule |
| --- | --- |
| Clover Downs | The rail gives extra pace when clear |
| Bramblebank | Hold before calling a clear rail or outside route for a stronger surge |
| Saltwind Strand | A wide move spends two grit. Clear sand makes it the strongest normal surge |
| Lantern Summit | The final call has double its usual effect, including poor calls |

| Tour | Added rule |
| --- | --- |
| County Circuit | Learn basic odds, commissions and facilities |
| Provincial Cup | Call every clear line for two extra fame |
| Royal Invitational | A winning ticket on the longest price returns 30% more |
| Crown Championship | Use all three different actions to boost the runner on the home straight |

Promotion resets local facilities and bankroll. Each prestige tier permanently improves the selected runner's finish score by 0.095, adds two tokens to each appearance fee and increases starting funds by 20. The ledger, collection and career statistics carry forward.

## Pricing and signals

Every runner receives a form weight between 0.78 and 1.38. The track and weather favour one of three traits, increasing a matching weight by 32%. The programme shows each runner's share of total weight. The tote quotes a total return of 0.96 divided by that base chance, rounded to the nearest tenth. Stakes are deducted on placement. A 10-token winning ticket at 2.7 returns 27, for a net ticket gain of 17. The appearance fee is separate.

The winner maximises the logarithm of the runner's weight plus a seeded Gumbel sample. Before coaching, this gives each runner a win probability proportional to the printed form weight. Training, prestige and live calls add to the selected runner's score after the quote is printed. A long-priced runner can still win without any calls.

Each runner starts a heat with two grit available to the player. Holding refreshes one grit up to three. The rail or outside ordinarily spends one grit and helps on a clear line. A mistimed surge, blocked line or unaffordable move can lose pace. Missing a signal has zero effect. Course rules modify these choices, so an active player can conserve a move for the final climb or spend two grit on clear beach sand. Stage conditions, temporary drift during the race, course signals and final score samples come from the same immutable card seed.

Training facilities improve pace, press facilities accelerate unlocks, and the tote office compounds winning returns. Levels cost 42, 95 and 175 tokens. A purchase reserves the smallest ticket. Each finish pays at least seven tokens, keeping a new ticket affordable through losing streaks.

## Verification

Run from the repository root with Godot 4.7.2.

```sh
godot --headless --path . --script res://tests/campaign_test.gd
```

The suite covers legal ticket prices, duplicate settlement, exact mid-heat JSON restore, malformed saves, visible finish order, course grit rules, championship completion, prestige, facility caps and payout recovery. The balance audit runs 96 accelerated careers across three policies. It does not measure human engagement.
