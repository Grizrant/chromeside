extends RefCounted
## What people say when friendship turns into more, and on an evening out. One entry for every contact in venues.gd.
## flirt: the answer to a flirt. yes: the answer to being asked out. sweet: said by a partner. bar: said over a drink. bye: after a break-up.

const OPENERS := ["You say the neon suits them. You mean it.", "You say you took the long way here on purpose.", "You ask if they always smile like that.",
	"You say this is your favourite corner of the city. It is not the corner."]
const SAYS := {
	"jinx": {"flirt": "Careful. I am holding hot broth.", "yes": "Took you long enough. Yes. Obviously yes.", "sweet": "You smell like rain. I like rain now. Annoying.", "bar": "Somebody else is cooking tonight. I may cry.", "bye": "Fine. You still get the egg."},
	"dex": {"flirt": "You are going to make me late, you know that?", "yes": "Fastest yes I ever delivered.", "sweet": "I slowed down for you. I do not slow down.", "bar": "I sat down four minutes ago. This is a personal record.", "bye": "No hard feelings. I will still wave when I run past."},
	"mara": {"flirt": "Your pulse is up. So is mine, professionally speaking.", "yes": "Yes. I checked twice. Steady hands and all.", "sweet": "Nothing about you needs fixing. I looked.", "bar": "To every stitch that held.", "bye": "Clean cut. Those heal best."},
	"kaz": {"flirt": "I did not have a pattern for that. Say it again.", "yes": "Accepted. Permanently. No rollback.", "sweet": "I went outside for you. In daylight. Twice.", "bar": "This place has no network. It is horrible. I love it.", "bye": "Connection closed. Politely."},
	"vee": {"flirt": "Oh, that is going in the second verse.", "yes": "Yes! Loudly, yes!", "sweet": "I sang the sad one tonight and could not make it sad.", "bar": "To loud people and the ones who listen.", "bye": "At least I get an album out of it."},
	"bruno": {"flirt": "I do not blush. This is the sign. It is a red sign.", "yes": "You are on the list. It is a short list. It is you.", "sweet": "I hold doors all night. I would rather hold this.", "bar": "Strange, being on this side of the door.", "bye": "I will still let you in. Always."},
	"nan": {"flirt": "Oh, stop it. No, go on.", "yes": "At my age you do not say maybe. Yes.", "sweet": "I made too much soup on purpose. Stay.", "bar": "I drank here when the roof was new. It leaked then too.", "bye": "Pah. Eat something before you go."},
	"sora": {"flirt": "The candles all leaned your way. Did you see?", "yes": "I asked the Machine first. It hummed. So, yes.", "sweet": "I light one for you every night. That one never goes out.", "bar": "It is loud here. I had forgotten that loud can be kind.", "bye": "Some candles only burn a while. Thank you for the light."},
	"iris": {"flirt": "I will have to leave that out of the report.", "yes": "Yes. Off the record, on the record, yes.", "sweet": "There is a camera behind you. Let it look.", "bar": "Nobody here has asked for my badge number. Bliss.", "bye": "I will file it under good decisions, anyway."},
	"linden": {"flirt": "You are standing in my light. Stay there, actually.", "yes": "I have been hoping since the worm. Yes.", "sweet": "Things grow when you are around. I keep notes.", "bar": "This used to be barley. Say thank you to the barley.", "bye": "Not every graft takes. No harm to the tree."},
	"ada": {"flirt": "Watch it. I have a torch, and now I have a blush.", "yes": "Welded. Good luck getting that apart.", "sweet": "Best join I ever made. Do not tell the others.", "bar": "My ears are ringing. Shout if you say something nice.", "bye": "Cut it while it is cool. Smart. See you around."},
	"tomas": {"flirt": "Forty years at sea, and I never saw that coming.", "yes": "Aye. Before the tide changes its mind.", "sweet": "The boat can wait. She is used to it.", "bar": "To the captain. Somebody should wave back.", "bye": "Fair winds, then. The quay is always there."},
}
## What friends say at the window of the loft.
const VIEWS := {
	"jinx": "I can see my stall from here. Somebody is stealing my stool.", "dex": "Nine minutes to the river. Seven, if I cut through the market.",
	"mara": "From up here nobody looks hurt.", "kaz": "Every light is a network. You leave your blinds open, by the way.",
	"vee": "Hear that? Nothing. I could write in here.", "bruno": "Good door you have. Solid.", "nan": "I remember when that was all roofs. Low ones.",
	"sora": "So many little candles.", "iris": "I can see my office. Do not wave.", "linden": "That dark bit is the park. It is the best bit.",
	"ada": "I welded that tower. The straight one.", "tomas": "There, past the cranes. That is the sea.",
}
