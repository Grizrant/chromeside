# Game rules

Time: 1 real second = 1.5 game minutes while walking. Menus and minigames pause the clock;
actions advance it. Needs (0-100): food, energy, hygiene, fun, social.
At 0 food or energy you pass out, pay up to 100c and wake at home.

Skills (up to 10, never fall): Tech +8% netrun pay a level and Helix promotions, Body +2% speed a level and a wider lift
zone, Charm +1 bond a level from each chat. Mood is the average of the needs; below 40, Helix pays 30% less.
Every meter and skill explains itself in a tooltip. The texts are in `scripts/stat_tips.gd`: change them with the rules.

Rent: 150c on days 4, 7, 10... More than 150c owed locks the Home Pod. Owning the loft ends rent.
Main goal: buy the Skyline Loft for 25,000c.

| Venue | What you do |
|---|---|
| Home Pod | Sleep, nap, shower, eat paste, pay rent, change clothes |
| Noodles 24/7 | Eat, chat, cooking shift (16c a bowl) |
| Helix Corp | Daily shift with sorting game (06:00-14:00), night course |
| Afterglow | Dance (rhythm), work the room (19:00-04:00) |
| Iron Grid Gym | Power lift, shower |
| Data Den | Black ICE, Sequence, Circuit, Cipher |
| Dash Couriers | Timed delivery on foot, to any of 279 addresses |
| Ripperdoc | Legs 450c, stomach 350c, heart 500c, neural chip 700c |

Jobs: Data janitor 120c, Junior analyst 200c (Tech 4, 3 shifts), Systems architect 340c (Tech 7, 8 shifts).

Contacts (friend at bond 60): Jinx half-price noodles, Dex +30% delivery pay, Mara 25% off cyberware,
Kaz one forgiven netrun mistake, Vee free club entry.

## Acting things out (build 8)
- Picking something that involves another person plays a short scene (2 to 8 seconds). The menu and meters hide, and come
  back when it ends. Space, E, Esc, a click or a gamepad button skips it.
- Costs, time and needs change after the scene, so quitting halfway costs nothing.
- Sleeping is acted out too (build 10): the player sits down on the bed and lies back, the clock runs under a blanket, and they
  get up again. The capsule hotel and the hotel cut to a cabin of their own.
- Contacts wave to strangers and shake hands from bond 30.
- People in the crowd who meet sometimes stop for a word. A few small groups always stand talking near the venues.

## Clothes (build 10)
- Six outfits (`FITS` in `state.gd`) in eight colours (`JACKETS`), for the female and the male player. All are free and owned
  from the start, and change nothing but looks.
- They are chosen on the title screen, and changed at the wardrobe in the Home Pod and in the loft once it is bought.
- Twelve kinds of passers-by in seven colours.
- The title screen has music but no rain or thunder.

## Buildings and rooms (build 7)
- Every building can be entered: the nine venues, and 60 others that use 14 kinds of room.
- Venue actions happen at marked spots inside (the bed, the shower, the counter) instead of one menu at the door.
- Rooms that are not venues offer one or two small things. They are never better value than the venues:

| Room | Offers |
|---|---|
| Minimart | snack 14¢, coffee 9¢ |
| Pawn shop | haggling, free fun and company |
| Pharmacy | stim patch 35¢, wipes 10¢ |
| Bar | a drink 15¢, social and fun |
| Capsule hotel | 3 hours of sleep 22¢ |
| Arcade | fun 10¢ |
| Laundromat | hygiene 12¢ |
| Shared flat | tea, social |
| Corporate lobby, server floor | a short rest |
| Workshop | an hour of help, Tech + |
| Warehouse | an hour of work, 12¢ |
| Vertical farm | a real tomato 20¢ |
| Shrine | incense 5¢ |

- A courier job taken at the desk inside allows five extra seconds to get out of the door.

## Districts (build 9)
The city is nine by nine blocks. The middle five by five is the Chromeside Plaza. Since build 16 its only venue
is the ripperdoc; ordinary houses stand where the others were (`VACATED` in `city.gd`), and each venue has a block of its own elsewhere:

| Venue | District |
|---|---|
| Home Pod (where a new life starts), Dash Couriers | The Docks |
| Helix Corp | Helix Heights |
| Noodles 24/7 | Lantern Quarter |
| Afterglow | Red Light |
| Data Den | The Slums |
| Iron Grid Gym | The Smelter |
| Skyline Loft | Greenbelt |

Jinx, Dex, Kaz and Vee moved along with their venues. Every other door is where it was in build 15. A save from before the move loads into the
same room at its new address, with everything in it; a parcel under way is dropped, and the player is told once (save key `city`).

| District | Feel | Something to do |
|---|---|---|
| Red Light | Neon arches, clubs, lounges, hotels, karaoke, doormen, busiest at night. Not explicit: no nudity or sexual content | leave a wish at the Heart |
| The Slums | Sheet-metal shacks, container homes, a leaning unfinished tower, fires, washing lines | shoot hoops: fun, Body + |
| Lantern Quarter | Paper lanterns, gates, market stalls, shrines | candle for the Last Machine 4¢ |
| Helix Heights | Clean glass towers, pools, cameras | sit by the pools |
| Greenbelt | Biodome, greenhouses, vertical farms | breathe at the vents |
| The Smelter | Furnace, tanks, ash that falls in any weather | pick through scrap, 10 to 18¢ an hour |
| The Docks | Containers, cranes, a moored ship, open water | fish for an hour, sometimes 20¢ |

- Metro station in each district: 6¢ and 15 minutes a ride, not while carrying a parcel. Free once every district has been visited.
- Three kinds of run (build 18), see "Parcels to every door".
- New rooms: lounge (cocktail 22¢), hotel (3 hours of sleep and a shower 38¢), karaoke 16¢, slum home (free soup).
- N opens the city map. The small map follows the player.

## Locals (build 11)
One person to befriend in each new district, with the same rules as the five in the core (friend at bond 60).

| Who | Where | Friend perk |
|---|---|---|
| Bruno, doorman | Red Light | bars, lounges, karaoke and hotels cost half |
| Nan, soup cook | The Slums | soup in the slums is a full meal |
| Sora, shrine keeper | Lantern Quarter | candles and incense free, twice as calming |
| Iris, Helix analyst | Helix Heights | Helix shifts pay 15% more |
| Linden, grower | Greenbelt | vertical farms feed you for free |
| Ada, welder | The Smelter | scrap pays double, workshops teach twice as much |
| Tomas, fisher | The Docks | fish bite more than twice as often |

Two goals: the five contacts in the core as before, and a friend in every new district.

## Velvet Circuit and fewer streets (build 12)
A cabaret in the Red Light, on the heart court (door `-3_0_1`, room kind `revue`). Three dancers and a singer in evening
dress perform a routine of eight parts, 32 seconds at the tempo of the club music, around the clock. It is a stage show:
covering outfits, no undressing, no private dances, and the camera shows whole people.

| Menu entry | Cost | Effect |
|---|---|---|
| Watch the show | 26¢ | fun 26, social 8, 45 minutes |
| Order a cocktail | 22¢ | fun 12, social 12, 30 minutes |
| Tip the dancers | 10¢ | social 8, fun 3, 5 minutes |

Bruno halves the first two.

29 of the 144 stretches of street between blocks (20%) are built over: a low house with a door of its own, and a yard with
a tree where older doors need the room. The plaza, venues, signposted roads, metro stations and everybody's spots kept
their streets, and at most one arm of a crossing is closed.

## Romance (build 13)
All twelve contacts can be romanced, by a player of either look. All of them are adults (24 to 74). Scenes stay at flirting,
holding hands, hugs and a kiss.

- Flirt from bond 45: 20 minutes, spark +14 and 2 more per point of charm, 8 more on an evening out. Friends can hug.
- With spark 50 and bond 60 the player can ask them to be partners. One partner at a time.
- A partner can be kissed, and hanging out becomes a walk that ends in a kiss. Social drops 1.5 an hour instead of 2.2.
- Breaking up asks first, sets spark to 0 and bond to at most 60.
- Goal: find a partner.

## An evening out (build 13)
From bond 30: "Go out for drinks" with the contact, or "Call someone to join you" in a bar, a lounge or the Velvet Circuit.
Both sit at a table. The first round is 24¢, 38¢ or 46¢ for two (half with Bruno as a friend), 45 minutes, bond +6.

| Entry | Effect | How often |
|---|---|---|
| Another round | fun 12, social 12, bond +3 | bond for the first three |
| Swap stories | social 20, bond +9 | once |
| Dance together | fun 22, energy -7, bond +7 | once |
| Watch the show together (Velvet Circuit) | fun 26, bond +7 | once |
| Hold hands (partner) | social 10, fun 8, bond +5 | once |
| Flirt, ask out, kiss | as above | flirting once |

## Clothes (build 13)
13 tops and 12 bottoms, six of them skirts, for both looks. Any top goes with any bottom, each with its own colour. All free.
Eight whole outfits on the title screen and in the wardrobe. Skirts come with tights. Four more passers-by, 16 in all.

## Dancing (build 19)
Nine moves, made in `scripts/dance.gd` for each body the first time they are needed: groove, step touch, hands up, twist, point and roll,
grapevine, kicks, a slow sway for two and quick steps for turning round. Feet that stand do not slide. Everybody follows one clock on
the club music (`Dance.Beat`, `main.clock`), and a move lasts 8 beats.

- Club floor: three pairs face to face who dance the same, one alone, and the DJ. Each pair has its own order, and now and then they spin.
- Dance minigame: the panel stands on the right and the player dances on the floor beside it. Hits bring on a new move for that arrow, a
  miss drops back to the groove. The notes land on the beat.
- Evenings out: dancing face to face, a turn under the arm, then hands up with a friend, or a slow sway hand in hand with a partner.
- Velvet Circuit: point and roll, step touch, turns one after another, changing places, a kick line, a grapevine, turns together, a bow.

## The controls (build 19)
A and D (or left and right) turn the player, W and S walk ahead and back, slower backwards. The camera comes round behind while they walk
or turn. Looking around with the mouse holds it off until the next step. A gamepad's left stick still walks where it points on the screen.

## How people move (build 14)
`scripts/character.gd` lays these over the clips, for everybody within 22 m of the camera:

- **Hands** speed up and slow down on the way to `reach()`. A thing with the meta `grip` ("cup", "bowl", "pinch", see `GRIPS`) turns the wrist and
  closes the fingers. `sip(tilt)` brings the spot `edge` of the thing to the lips, wherever the head is.
- **Feet** stay where they are while somebody stands (`PLANTED` lists the clips), and follow in steps when they are too far off.
- **Head**: `nod()`, `chew()`, blinking. Turning the head takes some of the back along.
- **Body** leans into turns, and forwards or back with changes of speed.

Eating is in `scenes.gd`: `_slurp` (bowl and chopsticks), `_eat` (bites), `_sip` (glasses, cups, cans). `_use` takes away what was eaten.
Boxes are carried in both hands (`carry`, `reach_for`, `let_go` in `character.gd`; the boxes are in `gifts.gd`). Build 18: a delivery ends at the
door with somebody who takes the parcel (`deliver` in `scenes.gd`, the same person at the same door). Pay and count happen on arrival, before
the scene; the message comes after it. A present is unwrapped, and each contact gets their own (`present` in `gifts.gd`); from bond 60 a hug follows.

Things done alone have a stage of the kind "solo": `look` is what the player faces, `stand` where they go. New in build 14: nutrient paste,
dinner by drone, arcade, laundry, warm aisle, wish, candle, pools, vents, skyline.

### Going to bed (build 16)
- `scripts/bedtime.gd` moves the sleeper by curves for hips, back, hands and feet, fitted to the bed's height and edge; arms and legs follow. Tables: `_way_in`, `_way_out`, and the positions `BACK` and `SIDE`. `PACE` speeds it all up.
- `Character.give(rig)` hands a body to such a mover, `melt(seconds)` blends out of any pose, also across a change of place.
- `scripts/quilt.gd` and `shaders/quilt.gdshader`: the quilt lies folded on every bed the player can sleep in, is pulled up with the hands and drapes over the body on the graphics card. A room's bed comes from `_sleeper` in `interior.gd`.
- Skirts and the tails of coats are left out where the quilt lies over them (`tuck_skirt` passes its upper edge as a plane).

### Showers (build 16)
- `_shower` in `scenes.gd`; a room's shower comes from `_shower` in `interior.gd` (Home Pod, gym, loft). Water: `shaders/shower.gdshader`.
- Build 20: all three are built from the same pieces in `interior.gd`: `_walk_in` (tiles, tray, drain, glass), `_fittings` (pipe, mixer, hand shower, head), `_niche`,
  `_towels`, `_pane` (clear glass). Tiles are `shaders/tile.gdshader`, laid by position. Water, rings on the floor (`shaders/puddle.gdshader`), splashes and steam
  exist only while somebody showers (`_water`), and the tiles glisten meanwhile.
- Build 21: two surfaces at the same height flicker. `tests/rooms.gd` finds that in every room; rugs and floors one walks on are at most 2 cm thick, so that shoes do not sink in.
- A solid square (`shaders/censor.gdshader`) hides the body from the collarbones to the knees from every camera. It is there before the clothes change and goes after they are back; `tests/scenes.gd` fails if it is ever missing.
- What is worn under it is plain swimwear (`player/*_top_swim`, `*_low_swim`). There is no nudity in the models, and none may be added. The swimwear is not in the wardrobe.

### Her body (build 17)
- The female player has broader shoulders, a narrower waist, slimmer and slightly longer legs and light muscle tone. Natural, adult and not sexualised; keep it so. Build 18 made the bust larger (`breastSize` .76; from .8 on it pushes through the blouse), still in natural proportion, with nothing more revealing and no body detail showing through the cloth. How to change it: `assets/characters/README.md`.
- Tank and blouse are tucked into trousers, and the frill of the lace top hangs over any waistband (`tucked` in `fitting.gd`).

### Clothes that do not clip (build 21)
- `scripts/fitting.gd` fits a top and a bottom to each other once, when they are put on, and keeps the result. See `assets/characters/README.md`.
- Skirts, coat tails and long shirts are drawn with `shaders/drape.gdshader`. Everything that hangs follows the legs by one rule that depends
  only on the place (`_follow`), so a coat and the skirt under it swing as one. The shader then moves each point that a leg would come
  through out to the leg's surface, and lays short skirts down on raised thighs. `_drape` in `character.gd` passes the legs every frame.
  Standing still, the cloth keeps the shape it was made with (what the shader would push then is stored in the second UV set).
- Bone numbers in a mesh count in its `skin`, not in the skeleton; `_names` translates them.
- Long hair presses a thick collar down under it (`_pressed` in `headgear.gd`).
- Known: a point or two of a skirt can show through the coat over it at a full run, and hands can still touch a wide skirt.

## Instructions before every minigame (build 33)
Every minigame opens with a screen of its own: the goal, the controls, and the time and stakes. Nothing is paid, no time passes and no clock
runs until the player presses Start or Space. Back returns to the menu and Esc leaves, both for free. This holds for the four netruns, the cooking
shift, the Helix shift, the power lift, dancing, the sermon, the four games of the Loaded Die and the lock on a terminal table.
The Chromewire explains itself on the way in and in every district that is new in that run; the trace stands still meanwhile. The locks inside it start at
once, because the table outside has just explained the same lock and the trace does not wait. With minigames off there is nothing to explain.
The texts are `how`, `keys` and `ends` in `brief()` of each game, and `explain()` in `wire.gd`.

## Minigames can be switched off (build 15)
Settings, "Minigames: on/off", saved with the life (`mini`, on when missing). While off, everything that starts a minigame costs
the same time, money and energy and gives an ordinary result at once (`auto()` in `minigames.gd`):

| Game | Result without playing |
|---|---|
| Netruns | always succeed, 75% of the pay; full pay with Kaz as a friend |
| Cooking shift | 5 bowls, 80¢ |
| Helix shift | 9 of 12 filed, 105% of base pay |
| Power lift | 3 of 5 reps |
| Dance | 18 of 28 notes, 16¢ in tips |
| Sermon | 70% of the hall |

## Parcels to every door (build 15, three kinds of run since build 18)
| Run | Metres along the streets | Pay | Energy needed | Opens after |
|---|---|---|---|---|
| Short run | 30 to 130 | 25¢ + 0.45¢ a metre | 15 | at once |
| Cross-town run | 130 to 280 | 35¢ + 0.50¢ a metre | 20 | 3 deliveries |
| Long haul | more than 280 | 50¢ + 0.55¢ a metre | 30 | 8 deliveries in all |

Deliveries on time are counted from build 18 on (save key `drops`); older saves have no count and start at none. The district is picked first, evenly, then any door, venue or sight in it. The timer allows 8 m/s plus
9 seconds; the hardest run from the desk needs 7.1 m/s on the shortest way, a jog is 8.5. The city map (N) names the address.
Table: `RUNS` in `venues.gd`.

## Vending machines (build 18)
33 pairs, one machine for food and one for drinks: a pair to the right of every venue's entrance and three more by the doors of each
district, as far from the others as they fit. Prices and effects are in `vending` in `venues.gd`: 3¢ to 16¢, five minutes, always a little
worse value than noodles, a proper drink or sleep. What you buy is eaten on the spot (`_vend` in `scenes.gd`). Blue squares on the maps.

## Sleep till morning (build 19)
Next to the fixed hours in every bed (home, loft, sleep pods, hotel), from 18:00 to 6:30: `_till_morning` in `venues.gd`, up at
`State.MORNING`, 7:00. Rest grows with the hours at the rate of the normal sleep in that bed. Pods take 6¢ an hour, the hotel 11¢.

## The Skyline Loft (build 19)
36 by 30 metres, three times the floor of before: living room with a fire, bedroom behind slats, bath, dressing corner, kitchen with an
island, a table for eight, a pool with a tree, and a pool table. `_loft` and the `_loft_` functions after it in `interior.gd`.

Build 20: it costs 25,000¢ (`State.LOFT`); lives that own it keep it. On buying, `main.move_in` builds the room again in the dark, without the agent and the sign.
What the owner can do there is in `_loft` in `venues.gd`, the spots in `_loft_uses` and `_loft_places` in `interior.gd`, and the scenes in `scripts/homelife.gd`:
- Alone: cook, coffee, sofa by the fire, bath (the same square and swimwear as the shower, under foam), telescope, pool, koi, a record to dance to, a book.
- `scripts/pool.gd` is a real table: balls roll, bump and drop, and `aim` picks a shot that somebody beside the table can reach.
- Asking people over: "Invite someone over" by the door or at the sofa, or from a contact's own menu in the street. It is an evening out with the kind `loft`
  in `OUT`: bond 30 is enough, 15¢ a bottle, and besides the usual things there is pool, cooking and the view together. Partners can hold hands and kiss, no more.
- Party: 120¢, once a day (save key `party`), with the up to six people who know the player best from bond 30, at least two.

## The Last Order (build 15)
A job as leader of the people who believe in the Last Machine, the noodle robot. The hall is in the Lantern Quarter, across the road from
the statue (door `-3_-2_2`, room kind `order`, "O" on the map). It is satire about a made-up noodle cult: nobody gets hurt or fleeced.

- Take up the golden ladle: free, starts with 4 followers. Giving it up halves them, and the rest wait.
- Titles: Ladle Bearer, Voice of the Machine at 15 followers, Grand Oracle at 40 (a goal). At most 80 followers.
- Daily sermon: 2 hours, energy -12. Hold and release the voice to keep it inside a moving band; Charm widens the band.
  With `q` the share of the time inside: pay (30, 60 or 100 + followers) x (0.4 + 0.8q), followers +q x (4 + 0.6 Charm), Charm +.
  Below 30% two followers leave. Walking out halfway costs two as well, and the day's sermon.
- Look for followers in the market: 1 hour, energy -12, 2 to 4 and one more per 3 Charm. Serve free noodles 40¢: 5 followers.
- After a whole day without a sermon a tenth of them leave.

### Back rooms, members and errands (build 30)
Asked for by the owner: "expand the last order with backrooms and interactions to recruit cult members and send them on missions". Everything
else here is Claude's choice, and the lists and numbers are in `order.gd`. It stays comic: nobody is pressed, robbed or hurt.

- Behind the hall (door "Staff only", for the leader): kitchen, dispatch, bunks and the room of the little Machine, on one floor.
- Ten people stand in the streets while the player leads (orange dots). Each is won over by a bowl (15¢), a joke or somebody who listens (45 min); their
  first line tells which. The wrong one means "try again tomorrow". Room for 3, 6 or 10 by title. Each counts as a follower too.
- Skills Voice, Legs, Hands, Nerve from 1 to 3, seven points for everybody. Four practice points make a star, at most three; a star adds 1 to every skill.
  Errands give 2 points, or 1 if they fail; practising together (1 h, energy -8, once a day) gives 2.
- Errands: chance 50% + 15% x (average skill of the team - difficulty), between 10 and 95%. Each once a day, three at a time. The report is heard in dispatch.
  Failing costs nothing but the outlay, and whoever went sulks until midnight or until the player cooks (25¢, a meal for the player too).

| Errand | Skill, difficulty | People, hours | Costs | Brings | If it fails |
|---|---|---|---|---|---|
| Hand out paper hats | Voice 1 | 1, 3 h | 0 | 4 followers | 0 |
| Bring soup to the night shift | Legs 1 | 1, 4 h | 20¢ | 95¢ | 20¢ |
| Sing outside Afterglow | Voice 2 | 1, 4 h | 0 | 75¢, 1 follower | 15¢ |
| Queue for nothing | Nerve 2 | 1, 6 h | 0 | 6 followers | 10¢ |
| Mend the roof of the shrine | Hands 2 | 2, 5 h | 30¢ | 60¢, 4 followers | 0 |
| Look for a part of the Machine | Hands 2 | 2, 10 h | 60¢ | a part, 1 follower | 25¢ |
| Ask Helix for the spare ladle (Voice of the Machine) | Nerve 3 | 2, 8 h | 40¢ | 240¢, 2 followers | 0 |
| Run the great noodle relay (Voice of the Machine) | Legs 2 | 3, 8 h | 80¢ | 300¢, 6 followers | 40¢ |

- Six parts make the little Machine whole (a goal): then she serves a free meal once a day.
- There is no minigame in any of this, so it is the same with minigames off.

## Businesses to own (build 22)
Asked for by the owner: "make an owneble unique poi in each district for passive income". One in each district, the Plaza included; bought
once, and from then on it pays every midnight straight to the account, on top of anything else. Nothing has to be collected or kept up.
Which businesses, the prices and the income are Claude's choice. All numbers are in `LIST` in `business.gd`:

| Business | District | Price | A day |
|---|---|---|---|
| Pure Drop, water works | The Slums | 2,000¢ | 80¢ |
| Phoenix Forge, scrap forge | The Smelter | 3,500¢ | 140¢ |
| Blue Lobster, lobster farm | The Docks | 5,000¢ | 200¢ |
| Golden Hive, honey farm | Greenbelt | 6,500¢ | 260¢ |
| Paper Moon, tea house | Lantern Quarter | 8,000¢ | 310¢ |
| Nova FM, radio station | Chromeside Plaza | 10,000¢ | 390¢ |
| Lucky Sevens, casino | Red Light | 12,500¢ | 480¢ |
| Lucid, dream parlour | Helix Heights | 16,000¢ | 600¢ |

Each earns its price back in 25 to 27 days; all eight cost 63,500¢ and bring in 2,460¢ a day. For comparison: the top desk at Helix pays 340¢
a shift, rent is 50¢ a day, the loft costs 25,000¢. Buying needs the back rent paid. Each has one thing to do for anybody (`SERVES` in
`venues.gd`), free for its owner. The lever at Lucky Sevens pays 120¢ once in seven pulls of 20¢.
The full list with what is owned is under Goals (Tab), "Businesses". On the map they are ¢, gold for sale and green when owned.
Save key `biz`: kind -> `{day, got}`; lives from before do not have it and own nothing.

## The Loaded Die (build 23)
Asked for by the owner: "add gambling den to red light district". A back room without a licence, a street away from the Lucky Sevens casino, which
is a business to buy. In-game credits only. Which games, the stakes and the odds are Claude's choice; they are at the top of `gambling.gd`.
Every table takes 10¢, 50¢ or 200¢, a game lasts 15 minutes, and the measured part of all stakes that comes back is from `tests/odds.gd`:

| Game | A win pays | Comes back |
|---|---|---|
| Twenty-one | twice the stake; ace and ten at once 2.5 times | 100% played well, 96% played simply |
| Liar's dice against the twins | 1.9 times | 92% with sense |
| Three cups, up to five rounds | 1.2, 1.5, 2, 3, 5 times, and go on or take it | depends on the player's eyes; 38% blind |
| The rats | 2.5, 3.6, 5, 7 or 11 times; chances 36, 25, 18, 13, 8% | 87 to 91% |

Payouts include the stake. The house shows the player out for the day once they are 500¢ ahead. With minigames off a game is settled at once with
average luck. Leaving early costs the stake, except what was already decided. Save key `den`: `{day, ahead, all}`; older lives do not have it.

### Played at the table (build 24)
Asked for by the owner: "make animation for the slot mashines in Lucky Sevens and the games in the gambling den". The game is seen on the table in the
room, and the menu beside it only holds the buttons. Cards are dealt and turn over on the way; both cups of dice are shaken, slammed down and lifted; the
man behind the crate has his hands on the cups he moves; the rats run twice round the ring with their names over them. Chips go to and fro with the result.
At Lucky Sevens four machines are free: the lever comes down, the reels stop from left to right, the last one slower when it matters, and three sevens
bring lights and coins. The result is decided first and only acted out, so odds and pay are those of build 23. With minigames off the den is settled in the
menu as before.

## Beds (build 23)
Asked for by the owner: "adjust beds to fit chars". Heads used to hover 8 to 20 cm above the pillow, feet passed the end of the mattress and the lower
arm sank into it. All beds share one length (`MATTRESS`) and pillow place (`PILLOW`) in `interior.gd`; only the width differs. `tests/beds.gd`
measures head, feet, hands and hair of both bodies in all five. Since build 24 the legs lie together, side by side on the back and one on the other on the
side ("bring the chars legs together when sleeping"); the test measures the space between knees and ankles.

## The view from the loft (build 23)
Asked for by the owner: "improve the view from Skyline loft". `skyline.gd` builds a city of its own around the loft: towers with lit rooms, streets with
traffic far below, flying cars, a train, searchlights, signs and a koi of light. The walls have real openings with rain on the glass. It follows the
clock and the weather, and exists only while the player is in the loft. About 30 draw calls and 270,000 triangles.

## Hair (build 20)
- 20 hairstyles (`HAIRS` in `state.gd`) in 12 colours (`DYES`), for both bodies, free like the clothes. Chosen on the title screen and at the wardrobe. Save keys `hair` and `hc`; a life without them keeps the hair it had: the teal bob for her, the short teal crop for him.
- The title screen shows the character being made, turning on the right (`mirror.gd`). It is only there while the title is.
- Goggles and headphones sit on top of whatever hair there is, and long hair lies on the clothes (`headgear.gd`). What sticks out far, a bun or a ponytail, stays in front of a strap.
- The shower keeps the hair: `State.bathing`.

## The Chromewire (since build 25)
The owner's idea and name: a map under the city that one gets into through hacking; the first example lies under the Slums, with its terminal in the Data Den.
What it is for is still open. Everything below is Claude's choice and easy to change.
- In: the glowing table in the Data Den. 30 minutes and 10 energy, at least 15 energy. A lock of two rings; every miss takes 5 s off the trace.
- Inside: the real streets of the Slums as a wireframe. 110 s until the trace is complete (`wire.gd`). Watchers patrol the wires (3, or 5 once the Root is cracked); being seen costs 14 s.
- Nodes: Metro gate (free rides from the Slums until midnight), Vending grid (free machines in the Slums until midnight), Pawn ledger (data to carry to the exit, 110¢ before Tech and
  implants, once a day), and the Root, which listens once the other three are open: 300¢ once, Tech +, and metro and vending in the Slums stay free for good.
- Firewalls (owner, 2026-12-28: "some areas should be limited by your tech skill"), `zones` in `wire_map.gd`. Since build 27 the Slums need at most Tech 4 (owner: "lower the tech
  need in the slums to a max of 4 and then increase for each map in the chain"): the middle with the exit and the Metro gate is open to everyone, the east side (Pawn ledger) needs
  Tech 2, the south side (Vending grid) Tech 3, the west side (the Root) Tech 4. Whoever has cracked the Root of a district passes all its firewalls; opened nodes stay open.
- The owner finds 110 s fair (2026-12-28).
- Traced: thrown out, up to 20¢ and some fun lost, and the data with it. Opened nodes stay open for the day.
- Minigames off: no locks, no trace, no watchers, three quarters of the pay for the data (all of it with Kaz as a friend). Kaz also absorbs one miss on each lock.

### The chain (build 27)
Owner, 2026-12-28, asked whether each district should have a terminal or the districts should form a chain: "yes do both and add twists". Details are Claude's choice.
- Cracking the Root of a district opens a gate in it to the next one. The first time somebody comes through, the terminal in that district wakes up, and from then on one can start there.
- Every district has its own 110 s, which start on the first visit of a run and wait while one is elsewhere. Data from several districts can be carried out together; being traced loses all of it.
  One comes out at the terminal one went in by.
- The Docks (terminal at Dash Couriers): Metro gate and Dispatch (parcels pay 25% more until midnight) are open to everyone who gets there, Cargo manifest (160¢ before Tech and implants,
  once a day) and the Root (600¢ once, metro and parcels for good) lie behind a Tech 5 firewall.
- Twist of the Docks: four cranes drag containers along the streets. They block the way, and being run into costs 8 s and pushes the player along. With minigames off there are none.
- All eight (build 28; owner on the plan: "comtinue", on the Docks: "yes the cranes felt good", so 8 s per mistake and a warning beforehand are the yardstick). Each has the Metro gate (free
  rides from there), a node of its own, data to carry out once a day, and the Root behind a firewall. Whoever has cracked the Root of the one before gets everywhere but behind the firewall.

| | District, terminal | Tech | Its own node | Data, Root | Twist |
|---|---|---|---|---|---|
| 1 | The Slums, Data Den | 2, 3, 4 | free vending machines | 110¢, 300¢ | firewalls and watchers, nothing else |
| 2 | The Docks, Dash Couriers | 5 | parcels pay 25% more | 160¢, 600¢ | cranes with moving containers, 8 s |
| 3 | The Smelter, Iron Grid Gym | 6 | the gym is free | 190¢, 900¢ | lanes of the floor that glow 0.8 s, then burn 1 s, field after field; 8 s |
| 4 | Greenbelt, Golden Hive | 7 | free vending machines | 220¢, 1200¢ | hedges grow shut behind the player; a way round always stays, if need be the oldest withers |
| 5 | Red Light, Afterglow | 8 | working the room is free | 250¢, 1500¢ | eight decoys with the names of real nodes; no wire leads to them; 8 s |
| 6 | Lantern Quarter, Paper Moon | 9 | Noodles 24/7 is free | 280¢, 1800¢ | darkness; lanterns light up when one walks up to them, and the map shows only what is lit |
| 7 | Helix Heights, Helix Corp | 10 | shifts pay 25% more | 310¢, 2100¢ | cameras that call the watchers, and watchers that give chase, see below |
| 8 | Chromeside Plaza, Ripperdoc | 10 and the other seven Roots | implants cost 25% less | 400¢, 3000¢ | a little of every twist, dark only in the west |

  Data pays more with Tech and implants. What the own node gives lasts until midnight, and for good with the Root.
- Watchers in Helix Heights and the Plaza (build 29; owner on build 28: "i can't see how to avoid getting seen by watchers in helix heights"; they saw 15 m all round, at once, and nothing showed it). Now a
  watcher sees only the light on the ground before it: 13 m, about 63 degrees, not through walls or behind its back. It stops with a "?" and needs 1.3 s to be sure; whoever steps out in time is left alone. Then "!"
  and a chase to where it last saw the player, faster than walking, slower than sprinting, over after 2 s without sight or 8 s in all; afterwards it is blind for 4 s. A bite or a lock ends it too, and nothing
  bites for 1.5 s after a lock. Cameras need 0.8 s and call the watchers within 45 m to that place. `part=stealth` of the wire test proves that every node can be reached at walking pace without anybody getting sure.

## Streets without square edges (build 34)
Layout, doors, addresses and the places of the vending machines are those of build 33; only shapes and surfaces changed.
- **Kerbs and corners.** `M.kerb` sweeps a rounded nose round every block and leaves out sides whose street was built over (`Districts.closed`). `ground.gdshader` measures the distance to that kerb (`kerb()`), so gutter, painted line and the border of small setts all follow the corners. Crossings lie on the straight stretch before the corner, with studs on the pavement and a small steel ramp.
- **Surfaces.** Slabs lie in running bond with worn corners, repairs in the asphalt are poured shapes, dashes and bars have round ends, and a stop line stands before each crossing.
- **Furniture.** Lamps with a swan neck, turned bollards, barriers with the real profile, rounded bins, cabinets and stalls, striped cloth awnings (`Kit.cloth`), round planters, slatted benches, capsule cameras. The lamps stood about a metre out in the road and now stand on the pavement.
- **Fronts.** Half columns between the bays, a moulding under the signs and a sill under each shop window on the street side, rounded door frames and sign plates.
- **Cost.** `Kit.box` breaks the edges of boxes up to 11 m high in the city (`soft`), rooms keep plain ones. Merged parts share corners between triangles now: 17.7 million vertices became about 10 million, which more than pays for the round shapes.

## Menus and display (build 34)
- The title screen has two pages: Continue, New life, Quit and graphics; and the page where a new life is made. That page warns when it would
  replace a saved life. The character on the right is the one from the save until a new one is being made.
- Graphics picked on the title screen also count for the saved life.
- A menu keeps its title and its way out in place while the rest scrolls. Prices stand on the right in amber, what is worn or chosen has a tick,
  and an entry that cannot be chosen says why.
- Lines of a menu text that begin with "✔ " or "○ " become a list with drawn signs; "(3/8)" in one becomes a small bar.
- Up and Down choose in a menu, Enter or Space (A on a gamepad) takes it. Nothing is chosen until Up or Down is pressed, so that skipping a scene
  never buys anything. Key caps show the gamepad's buttons while one is used.
- Districts nobody has visited are dark on the city map.

## Interface (build 36)
- The owner asked for a professional look. Neutral dark, white text in three strengths, one accent (amber: the main button, what is chosen, prices) and one alarm colour. The neon belongs to the city and the logo.
- Barlow for everything on the interface; Chakra Petch stays on the signs of the city.
- No boxes around boxes: the display lies on soft shadows, lists are separated by hairlines, only the entry under the mouse or the choice is filled.
- A place or person opens at the right edge, so the street and the meters stay in view. The clock and small map make room for it.
- Smallest text is 15 at 1600x900, normal text 17 to 19.
