--!strict
-- What people say and do at the Neon Palm Awards (Leonida Films, by kziox). Each line comes with what the winner does while
-- saying it: cheer, dance, selfie, phone, toast, cool, flirty, tears, tired, guns, photo, calm.
local L = {}
L.DO = {
    cheer = { 0x739EC644 }, dance = { 0xA9227024, 0x2D4B22B4, 0xAF92DD46, 0xC3ED327F, 0xC8C29E86, 0x6BDDE801 }, selfie = { 0x966B6182 }, phone = { 0xA98783F1 },
    toast = { 0x0B063999 }, cool = { 0x240964F6, 0x209CE39D }, flirty = { 0x08F52994 }, tears = { 0x151CCB19 }, tired = { 0xCFC20DF1 }, photo = { 0x8DCC66AD }, calm = { 0x219B88D6 },
} :: { [string]: { number } }
L.PARTY = { 0xA9227024, 0x2D4B22B4, 0x24B4D1A8, 0xC8C29E86, 0x562CB17D, 0x77B9DB1C, 0xAF92DD46, 0x7785B0CE, 0xC3ED327F, 0xB99AA242, 0x7801796B, 0x6BDDE801, 0x739EC644, 0x0B063999, 0x92372543, 0xEC6DDEF7 }
L.SOLO = {
    { "Мам, я же говорил(а), что это настоящая работа!", "phone" }, { "Hold on. Everybody smile. This one's for my followers.", "selfie" }, { "I'm not crying. It's the lights. It's the lights!", "tears" },
    { "Drinks are on me! Actually, on the studio!", "toast" }, { "I knew it. I just wanted to hear you say it.", "cool" }, { "Turn the music up! I'm not leaving this stage!", "dance" },
    { "Five years ago I was parking cars outside this building.", "calm" }, { "To my ex: channel four, right now. Look at me.", "photo" }, { "I practised this in the shower and it was much better there.", "calm" },
    { "Vice City, make some noise!", "cheer" }, { "I need to sit down. Who has a chair? Who has water?", "tired" }, { "This is heavier than my last pay cheque.", "calm" },
    { "My agent said don't dance. My agent isn't here.", "dance" }, { "Thank you to the director, who said 'one more time' forty times.", "tired" }, { "I'd thank my acting teacher, but he told me to try plumbing.", "cool" },
    { "Somebody call my grandma. She voted for me nine times!", "phone" }, { "I'm putting this in my car. On the dashboard. Forever.", "cheer" }, { "No speech. Just this.", "dance" },
    { "I want to thank the neighbours for not calling the police. Twice.", "calm" }, { "Is this thing on? Good. I WON!", "cheer" }, { "I had a list of names. I lost the list. You know who you are.", "tears" },
    { "I'd share it, but look at it. It only fits one hand.", "cool" }, { "Everyone who said no to me: hello. Nice seats back there.", "photo" }, { "I wore my lucky underwear. That's all I'm going to say.", "flirty" },
    { "This is for every kid with a dream and a bad haircut.", "calm" }, { "I've run out of words, so here's my best move.", "dance" }, { "My landlord is watching. The rent is coming, I promise!", "phone" },
    { "To the crew, who saw everything and said nothing. Legends.", "toast" }, { "They told me to be humble. I'll start tomorrow.", "cool" }, { "One picture. Two pictures. Okay, twelve pictures.", "selfie" },
    { "I'd like to thank sunscreen. And whoever invented Fridays.", "flirty" }, { "Do I get to keep the microphone too?", "calm" }, { "I didn't sleep for three days. Worth it. So worth it.", "tired" },
    { "My dog is at home, wearing a bow tie. This is for him.", "tears" }, { "If you can hear me in the back, you can't afford me now.", "cool" }, { "Leonida made me. Leonida can have the first drink.", "toast" },
    { "I promised I wouldn't scream. I lied!", "cheer" }, { "Wait, let me go live. Okay. Say hi to Leonida!", "selfie" }, { "I beat people I had on posters in my bedroom.", "tears" },
    { "Whoever writes my lines, please write me something now.", "calm" }, { "I'm going to call everyone I know. Starting with my dentist.", "phone" }, { "You like me. Statistically, most of you like me.", "flirty" },
    { "This one goes out to the guy who held the umbrella.", "toast" }, { "My knees are shaking. Let's call it dancing.", "dance" }, { "Give it up for the losers. I was one for six years.", "cheer" },
    { "I'll be signing autographs at the burger place across the road.", "calm" }, { "I came for the free food. This is a bonus.", "toast" }, { "Next year I'm bringing a bigger bag.", "cool" },
    { "I owe this to hard work, luck and very tight trousers.", "flirty" }, { "Look up. That's where I'm putting my name next.", "photo" }, { "I should thank my husband. I don't have one. Interested?", "flirty" },
    { "Pinch me. No, not you. Somebody I know.", "tears" }, { "I said I'd quit if I lost. Bad news, everybody.", "cool" }, { "We shot that scene in a thunderstorm. My hair never recovered.", "calm" },
    { "Can we do that again? I blinked.", "photo" },
}
L.TWO = {
    { "She carried me. Sometimes literally.", "cheer" }, { "We'd like to thank each other. You first.", "flirty" }, { "Best partner I ever had. Don't tell the others.", "toast" }, { "One trophy, two of us. This is going to be a fight.", "cool" },
    { "We finish each other's...", "calm" }, { "Everybody get in! No, just the two of us. Smile!", "selfie" }, { "We rehearsed a handshake. We forgot the handshake.", "dance" }, { "Day one, we couldn't stand each other. Look at us now.", "tears" },
    { "He snores in the trailer. There, I said it.", "cool" }, { "Chemistry can't be taught. Believe me, they tried.", "flirty" }, { "This is the longest we've stood still together.", "calm" }, { "We bet on losing. We owe each other dinner.", "toast" },
    { "Same team next year. It's in the contract.", "cheer" }, { "Hold my hand, I'm going to faint.", "tired" }, { "They said we had no spark. Who's got a lighter?", "dance" }, { "Mom, this is the one I told you about!", "phone" },
    { "Half for you, half for me, and the box for the director.", "calm" }, { "Two people, one take, zero regrets.", "cool" }, { "We're not a couple. Please stop asking. Okay, ask again.", "flirty" }, { "Let's give them the ending they wanted. Music!", "dance" },
}
L.HOUSE = {
    { "Every light bulb in that studio is getting a raise.", "toast" }, { "We started in a garage. It still smells like a garage.", "calm" }, { "To the accountants: see? See?!", "cool" }, { "Our secret? We feed people.", "cheer" },
    { "The set caught fire twice. We kept both takes.", "photo" }, { "We'd like to thank the city for the permits we never asked for.", "calm" }, { "Next year: bigger sets, smaller catering bill.", "toast" }, { "Half of this belongs to the cleaning team. The bigger half.", "cool" },
    { "We'll frame it and hang it over the crack in the wall.", "toast" }, { "Everybody gets Monday off. Monday morning. Until nine.", "calm" },
    { "Thank you. My accountant is crying, and for once it's joy.", "toast" }, { "I came by helicopter. I'll leave by helicopter. With this.", "cool" }, { "Money can't buy awards. I asked.", "calm" },
    { "This goes in the yacht. The big one.", "toast" }, { "I'd like to thank me, for paying for everything.", "cool" }, { "Everyone on my crew gets a bonus. A small one. Tasteful.", "calm" },
    { "Darling, I had the shelf built in March.", "photo" }, { "To art. And to the forty percent on top of it.", "toast" },
}
L.RIVAL = {
    { "Second place is a beautiful place. Enjoy it, you know who.", "cool" }, { "I'd say it was close. It wasn't close.", "cool" }, { "Somebody get my rival a tissue. Front row, on the aisle.", "photo" }, { "Say cheese, losers!", "selfie" },
    { "I wrote this speech in January.", "calm" }, { "I dedicate this to everyone who took the jobs I turned down.", "toast" },
}
L.ME = { -- Jason and Lucia
    [15] = { { "I'm not good at this. Thanks. That's it. Thanks.", "calm" }, { "Where I'm from, you win something, you don't stand still.", "dance" }, { "Lucia, I told you I'd bring something home.", "phone" }, { "I've had better odds in worse rooms. I'll take it.", "cool" }, { "First time a room full of people clapped and nobody chased me.", "toast" } },
    [16] = { { "They counted me out. Count again.", "cool" }, { "This is for everyone who got a second chance and used it.", "tears" }, { "Jason, put a shelf up. We're going to need a shelf.", "phone" }, { "I don't do speeches. I do results.", "cheer" }, { "Vice City, you finally got my name right!", "dance" } },
}
L.FEUD = { -- to the one they can't stand, who just lost to them
    { "%s, can you see it from there? Should I hold it higher?", "photo" }, { "I'd like to thank %s. For trying.", "cool" }, { "%s, save my seat. I'll be up here a while.", "cool" },
    { "Somebody check on %s. No, not yet. Let me enjoy this.", "toast" }, { "This one's for you, %s. I mean, it's mine. But you know.", "flirty" }, { "%s bet me a car. It's outside, I hope? Keys, please!", "cheer" },
}
L.FEUD_LOST = { "%s? Of all people?!", "I taught %s everything. That was my mistake.", "If %s looks at me, I'm leaving.", "Fine. Good for %s. Whatever.", "I'm clapping with one hand. For %s.", "Tell %s the car is a rental." }
L.LOST = { "I'm fine. I'm FINE. Totally fine.", "It's an honour just to be... no. No, it isn't.", "I want a recount.", "I didn't even want it. Look at my face. See?", "Clap, smile, breathe. Clap, smile, breathe.", "There's always the free bar.", "Next year. Write that down. Next year.",
    "My speech was so good. You'll never know.", "Great. Now I have to be nice about it.", "Is it too late to vote?", "I'm happy for them. Ask me again tomorrow.", "I shaved for this." }
L.HOST = { crowd = { "You clicked. You watched. You know who you are.", "The people have spoken. Loudly, and at three in the morning." }, studio = { "The buildings where the magic, and the plumbing, happens.", "For the best sets, and the best sandwiches." },
    pair = { "Some people just have it together. We tried it with a fork and a socket.", "Two people, one spark. Fire department on standby." }, man = { "Они плакали, кричали, скидывали рубашки. В основном это.", "Four gentlemen. One trophy. No refunds." },
    woman = { "They ruled every scene they walked into.", "Four ladies who never needed a second take. Fine, one did." }, film = { "The big one. Phones away. Not you, you're live.", "The last envelope. After this, the bar is open." } } :: { [string]: { string } }
return L
