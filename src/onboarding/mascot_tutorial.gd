class_name MascotTutorial

const IMAGE_DIR: = "res://assets/ui/nova"
const STEPS: = [
	{"id": "welcome", "pose": "mascot_welcome", "text": "Oh! A new one. Well hello, you 💜"}, 
	{"id": "intro", "pose": "mascot_wink", "text": "I'm Nova, the assistant of this computer. Get this straight: I live inside it, and I see absolutely everything you do."}, 
	{"id": "messages", "pose": "mascot_ok", "apps": ["messages"], "text": "That’s Messages. That’s where your life plays out: your girlfriend, your mates, your boss. It all goes through there."}, 
	{"id": "gallery", "pose": "mascot_wink", "apps": ["gallery"], "text": "The Gallery keeps every photo anyone sends you. Every single one. Including the ones you'll look at twice."}, 
	{"id": "stats", "pose": "mascot_think", "apps": ["stats", "story_tree"], "text": "Relationships and the Story tree are coming in a future update. Open them if you like — they already show you what is on the way 💜"}, 
	{"id": "money", "pose": "mascot_proud", "apps": ["wallet", "crypto"], "text": "Wallet and Crypto handle your money and your investments."}, 
	{"id": "work", "pose": "mascot_ok", "apps": ["browser", "mail", "wixel"], "text": "The Browser, Mail and Wixel are your workspace. Read the briefs, then build your projects."}, 
	{"id": "saves", "pose": "mascot_think", "apps": ["saves"], "text": "Saves keeps your game. It already saves on its own, but you can put it in a slot — and it will follow you into the next days of the game."}, 
	{"id": "slutify", "pose": "mascot_wink", "apps": ["slutify"], "text": "Slutify is the music. Start a track and close the window, it keeps going — the buttons are up top, next to the volume."}, 
	{"id": "settings", "pose": "mascot_secret", "apps": ["settings"], "text": "In Settings you can change the display, the language, and switch between desktop and phone."}, 
	{"id": "desktop", "pose": "mascot_excited", "text": "In desktop mode, move, resize, minimize or maximize the windows just like on a real computer."}, 
	{"id": "bye", "pose": "mascot_bye", "text": "There, you know everything. Have fun… and behave. Or don't 😘"}, 
]





const FIVURR_STEPS: = [
	{"id": "fivurr_wake", "pose": "mascot_excited", "text": "Ooooh, Fivurr 👀 Wait, wait, let me explain before you start clicking everywhere."}, 
	{"id": "fivurr_publish", "pose": "mascot_ok", "text": "You publish your listing here, and that is all you ever do on this site. After that the clients come to you."}, 
	{"id": "fivurr_rhythm", "pose": "mascot_think", "text": "Every day, one or two clients write to your Mail. No more than that. So a mail you let slip is a day thrown away."}, 
	{"id": "fivurr_life", "pose": "mascot_secret", "text": "And their offers do not wait forever: after two days the client has found someone else, and the mail disappears."}, 
	{"id": "fivurr_brief", "pose": "mascot_wink", "text": "The mail tells you everything: the category, the two colours, the header, the section, the footer and the logo. Read it properly — it is your shopping list."}, 
	{"id": "fivurr_accept", "pose": "mascot_proud", "apps": ["mail"], "text": "You accept, and then it is serious: one project at a time. No double life — you finish before you take another."}, 
	{"id": "fivurr_timer", "pose": "mascot_excited", "apps": ["wixel"], "text": "The clock starts when you launch the project in Wixel: thirty seconds. Not thirty minutes. Thirty. Seconds. Go over and the client leaves and you get nothing."}, 
	{"id": "fivurr_score", "pose": "mascot_think", "text": "On delivery he counts what is off. Zero mistakes: paid in full, five stars. One mistake: 80% and four stars. Two mistakes: half and three stars."}, 
	{"id": "fivurr_fail", "pose": "mascot_secret", "text": "Three mistakes or more and he pays nothing at all and leaves you one star. And you only deliver once, so check before you press 😬"}, 
	{"id": "fivurr_reputation", "pose": "mascot_proud", "text": "Your stars push your rates up. A beginner scrapes forty euros, a five-star profile asks for three hundred. That is where it gets interesting 💜"}, 
	{"id": "fivurr_bye", "pose": "mascot_bye", "text": "There, you know everything. Read, count, click fast. Go on, I am watching 😘"}, 
]













const QUEST_STEPS: = [
	{"id": "quests_wake", "pose": "mascot_excited", "text": "Ooooh, Quests 👀 Hold on, this one I want to explain myself."}, 
	{"id": "quests_cards", "pose": "mascot_ok", "text": "Look: one face per person. Lucia, NieR, Ruth. Tap a photo, and that's her page."}, 
	{"id": "quests_rendezvous", "pose": "mascot_wink", "text": "Each one has her quest card, and the button sets a date with her. The time is written on it, and that's exactly when she'll text you."}, 
	{"id": "quests_parallel", "pose": "mascot_laugh", "text": "And it puts nothing on hold. While that hour comes closer, Lucia keeps talking to you like nothing happened. NieR lands on top, like a real message in a real day."}, 
	{"id": "quests_skip", "pose": "mascot_proud", "text": "And if the story has nothing left to say, time runs on its own until the hour comes. You're never left staring at a day that won't move."}, 
	{"id": "quests_locked", "pose": "mascot_secret", "text": "Until the time comes, you can cancel. And if a card is dimmed, that conversation is waiting for the story to move forward: keep chatting, it will light up."}, 
	{"id": "quests_bye", "pose": "mascot_bye", "text": "Just remember this: nobody starts without you. You choose who to follow, you set the date. Go on, pick 💜"}, 
]











const PROLOGUE_STEPS: = [
	{"id": "prologue_wake", "pose": "mascot_excited", "text": "Hey 👀 Hold on two seconds I'm stealing the screen."}, 
	{"id": "prologue_over", "pose": "mascot_proud", "text": "There. The prologue is over. You just read that last conversation, and you know exactly what you did."}, 
	{"id": "prologue_serious", "pose": "mascot_secret", "text": "Now the serious part begins. And you'll have to keep up, because the game doesn't work the same from here on."}, 
	{"id": "prologue_icon", "pose": "mascot_ok", "apps": ["quests"], "text": "Look at your desktop. That icon wasn't there five minutes ago. Quests. That's your steering wheel now."}, 
	{"id": "prologue_open", "pose": "mascot_wink", "apps": ["quests"], "open": "quests", "text": "Go on open it, I'm watching."}, 
	{"id": "prologue_cards", "pose": "mascot_ok", "text": "One card per person. That's it. There's nothing else to understand on this screen."}, 
	{"id": "prologue_main", "pose": "mascot_think", "text": "At the top, in green: Lucia. She's the story, she never stops. You click, you land in her conversation, and it moves right away."}, 
	{"id": "prologue_side", "pose": "mascot_wink", "text": "Below, the others. And that's a whole different thing: their button doesn't open them, it sets a time. The hour is written on the card, and that's when she'll text you."}, 
	{"id": "prologue_parallel", "pose": "mascot_laugh", "text": "And it puts nothing on hold. While that hour comes closer, Lucia keeps talking to you like nothing happened. The other one lands on top, like a real message in a real day."}, 
	{"id": "prologue_skip", "pose": "mascot_proud", "text": "And if the story has nothing left to say, time runs on its own until the hour comes. You're never left staring at a day that won't move."}, 
	{"id": "prologue_lock", "pose": "mascot_secret", "text": "Last thing and it's the big one. You can cancel as long as nobody has written to you. After that it's too late: she talked to you, she's waiting for what comes next, and the card stays locked in whether you like it or not."}, 
	{"id": "prologue_locked", "pose": "mascot_think", "text": "And if a card is dark, it's waiting on the story. You go back to Lucia, you push, and it lights up again."}, 
	{"id": "prologue_bye", "pose": "mascot_bye", "text": "There you go. Lucia you push, the others you make time for. Your turn 💜"}, 
]













const NTR_STEPS: = [
	{"id": "ntr_wake", "pose": "mascot_excited", "text": "Hey 👀 Two seconds, I'm stealing the screen. Here's the NTR side of the story."}, 
	{"id": "ntr_hope", "pose": "mascot_wink", "text": "You told NieR “never”. So we play it with no masks, and I hope you'll like it 💜"}, 
	{"id": "ntr_icon", "pose": "mascot_ok", "apps": ["quests"], "text": "Look at your desktop. That icon just showed up: Quests. On this route, that's how everything moves forward."}, 
	{"id": "ntr_order", "pose": "mascot_think", "apps": ["quests"], "open": "quests", "text": "I'll open it for you. Ruth first: “A helping hand”. Then Lucia: “The big day”, then “Sunscreen”. In that order."}, 
	{"id": "ntr_laura", "pose": "mascot_secret", "text": "And move forward with Ruth as soon as you can: she's the one who'll hand you GhostLink, and Lucia will need it for what comes next."}, 
]
const NTR_LOCKED_STEP: = {"id": "ntr_locked", "pose": "mascot_secret", "text": "And if their cards stay shut, it's because this part is paid content. Lucia's card tells you which tier opens it."}
const NTR_BYE_STEP: = {"id": "ntr_bye", "pose": "mascot_bye", "text": "There you go. You set a time, and they text you right on the hour. Your turn 💜"}

const WIXEL_STEPS: = [
	{"id": "wixel_wake", "pose": "mascot_excited", "text": "Your first project is here 👀 Hold on, let me explain, or you will blow it."}, 
	{"id": "wixel_brief", "pose": "mascot_ok", "nodes": ["StudioBrief"], "text": "On the left, the client's order. Five lines: header, section, footer, logo and the two colours. That is your shopping list, everything is written in there."}, 
	{"id": "wixel_check", "pose": "mascot_wink", "nodes": ["StudioBrief"], "text": "And watch the dots at the end of each line. Green, it matches. Grey, it does not. As long as there is grey left, that is money out of your pocket."}, 
	{"id": "wixel_slots", "pose": "mascot_think", "nodes": ["StudioSlots"], "text": "On the right, the six slots. You click the one you want to fill: Header, Section, Footer, Logo, Colour 1, Colour 2."}, 
	{"id": "wixel_picker", "pose": "mascot_ok", "nodes": ["StudioPicker"], "text": "Just below, every model available for that slot. You click the right one and it stays marked, so you can see at a glance what is done and what is missing."}, 
	{"id": "wixel_stage", "pose": "mascot_proud", "nodes": ["StudioStage"], "text": "In the middle, the site repaints at every click. That is your check: if it does not look like what the client described, you put the wrong piece in."}, 
	{"id": "wixel_timer", "pose": "mascot_excited", "nodes": ["StudioTimer", "StudioStart"], "text": "And now the important part. LISTEN: you have thirty seconds to send. Thirty. The clock shows up here and it starts when you press Start, not before."}, 
	{"id": "wixel_deliver", "pose": "mascot_secret", "nodes": ["StudioDeliver"], "text": "When the five lines are green, you deliver with this button. Once only, no second try. Zero mistakes you get everything, one mistake you lose 20%, two cost you half, three and the client walks off without paying."}, 
	{"id": "wixel_bye", "pose": "mascot_bye", "text": "So read first, spot your pieces, and only then press Start. Go on, show me what you can do 💜"}, 
]

static func get_wixel_steps() -> Array: return WIXEL_STEPS.duplicate(true)
static func get_steps() -> Array: return STEPS.duplicate(true)
static func get_fivurr_steps() -> Array: return FIVURR_STEPS.duplicate(true)
static func get_quest_steps() -> Array: return QUEST_STEPS.duplicate(true)
static func get_prologue_steps() -> Array: return PROLOGUE_STEPS.duplicate(true)




static func get_ntr_steps(explain_quests: = false, content_ready: = true) -> Array:
	var steps: Array = NTR_STEPS.duplicate(true)
	if not content_ready: steps.append(NTR_LOCKED_STEP.duplicate(true))
	if not explain_quests:
		steps.append(NTR_BYE_STEP.duplicate(true))
		return steps
	for step: Dictionary in QUEST_STEPS:
		if str(step.get("id", "")) != "quests_wake": steps.append(step.duplicate(true))
	return steps
static func get_step(index: int) -> Dictionary: return STEPS[index].duplicate(true) if index >= 0 and index < STEPS.size() else {}
static func get_step_count() -> int: return STEPS.size()
static func get_pose_path(pose: String) -> String:
	var clean: = pose.strip_edges()
	if clean.is_empty() or clean == "mascot_present_fallback": clean = "mascot_ok"
	return "%s/%s.png" % [IMAGE_DIR, clean]
