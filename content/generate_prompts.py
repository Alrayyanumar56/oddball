"""Rewrites content/packs/prompts.json in the style of the short-form guessing videos:
questions that make people describe life AT the number or WITH the item, not yes/no trivia."""
import json, re

P = []
def add(scope, texts, regions=('*',), locale='en', tier='normal', family=True):
    for t in texts:
        slug = re.sub(r'[^a-z0-9]+', '-', t.lower()).strip('-')[:48].strip('-')
        P.append({'id': f'prompt-{scope.replace(":", "-")}-{slug}', 'scope': scope, 'text': t, 'tier': tier,
                  'regions': list(regions), 'locale': locale, 'familySafe': family})

# Works for any number theme: structure questions and "if this number were..." questions.
add('number', [
    'How many digits is it?', 'Is it a round number?', 'Is it negative?', 'Is there a decimal point in it?',
    'Is it a meme number?', 'Is it odd or even?', 'Does it end in a zero?', 'Is it smaller than 1?',
    'Could you count to it before this round ends?', 'Would it fit on a calculator screen?',
    'Could you fight off this many hamsters?', 'If this was your exam score, how would your parents react?',
    'If you had this many followers, would you be famous?', 'If this many people came to your wedding, is it a small one?',
    'If this was the temperature outside, would you leave the house?', 'If you ate this many samosas, would you survive?',
    'If this was your phone battery, would you panic?', 'If this many mosquitoes were in your room, could you sleep?',
])
add('money', [
    'If you stacked it in notes and stood on it, how tall would you be?',
    'What does your McDonald\'s order look like with this?', 'Could you pay for everyone\'s food tonight?',
    'What\'s the first thing you buy tomorrow?', 'Would you lend it to the person on your left?',
    'Could you buy the phone you\'re holding?', 'Would you need a bag to carry it in cash?',
    'Would the bank call you about it?', 'Could it fit in your wallet?', 'Would your relatives suddenly start calling you?',
    'Would you tell your mum?', 'Could you buy a PS5?', 'Could you rent a whole cinema for a night?',
    'Do you go home in a rickshaw or a private jet?', 'Would you keep it under the mattress?',
    'Could you buy everything in a corner shop?', 'Would a thief even bother?', 'How long until it\'s gone if you stop working?',
    'Would you still be sitting here, or on a yacht?', 'Could you buy a cricket team?',
])
add('money', ['How many plates of biryani is it?', 'Could you buy a goat for Eid?', 'Could you pay one month of uni fees?'],
    regions=('PK', 'IN'))
add('money', ['Could you buy a plot in DHA?'], regions=('PK',))
add('money', ['Kya is se ek plate biryani aa jayegi?', 'Ammi ko batao ge ya chupao ge?'], regions=('PK', 'IN'), locale='ur-Latn')
add('salary', [
    'What do you do for a living?', 'Do you check prices before ordering?', 'What car is parked outside right now?',
    'Do you pay your employees, or do they pay you?', 'Do you wake up before noon?', 'Could you afford your own wedding?',
    'Would a bank approve your loan?', 'Would you quit if your boss shouted at you?', 'Is your job legal?',
    'Could you support your whole family on it?', 'Do you wait for sales?', 'What does your Friday night look like?',
    'Do you fly economy?', 'Do people ask you for donations?', 'Do you even have a job, or is this pocket money?',
    'Do you get paid in coins?', 'Would you post it on LinkedIn?', 'Who pays when you go out with friends?',
])
add('salary', ['Would the aunties approve the rishta?', 'Do you have a driver, or are you the driver?'], regions=('PK', 'IN'))
add('salary', ['Is ki tankhwah mein ghar chal jata hai?'], regions=('PK', 'IN'), locale='ur-Latn')
add('age', [
    'Have you been born yet?', 'What do your knees say about stairs?', 'Are you allowed out after 10?',
    'Who\'s your favourite cartoon character?', 'What do you think of TikTok?', 'Do you remember life before phones?',
    'School, office or retired?', 'What\'s your Saturday like?', 'Do you still get pocket money?',
    'Do people give you their seat on the bus?', 'What\'s your bedtime?', 'Do you have grandchildren?',
    'Can you vote?', 'What\'s your biggest worry right now?', 'Do you know what a floppy disk is?',
    'Could you beat me in a race?', 'What\'s your go-to snack?', 'Have you met a dinosaur?',
])
add('age', ['Do people call you uncle?', 'Have you done matric yet?'], regions=('PK', 'IN'))
add('age', ['Ammi ab bhi daant ti hain?'], regions=('PK', 'IN'), locale='ur-Latn')
add('weight', [
    'Could I carry you up the stairs?', 'Would a plastic chair survive you?', 'Could a strong wind blow you away?',
    'Would you float?', 'Could you ride a bicycle without breaking it?', 'On a seesaw with me, who goes up?',
    'Could a pigeon carry you?', 'Do you need a crane to move?', 'Would the lift let you in?',
    'Could you be posted in an envelope?', 'How many of you make one elephant?', 'Would you break the bathroom scale?',
    'Could you sit on my shoulder?', 'What do you eat for breakfast?', 'Could you fit in a backpack?',
])
add('weight', ['How many of you fit in a rickshaw?'], regions=('PK', 'IN'))
# Generic fallback, for custom word packs: questions that work for a thing, a person or a place.
add('guess-it', [
    'Is it a real thing, not made up?', 'Is it older than you?', 'Have you seen it this week?',
    'Would your parents know what it is?', 'Is it famous outside this country?', 'Is it from a cartoon, a game or a film?',
    'Would you find it at a wedding?', 'Is it something you can touch?', 'Is it alive, or was it ever alive?',
    'Would you hear about it on the news?',
])
# One set per deck, so the suggestion fits what is actually being guessed.
add('guess-it:animals', [
    'Could it live in your house?', 'Would it eat you?', 'Can it fly?', 'Does it live in water?', 'Is it bigger than a goat?',
    'Would you see it in Pakistan without going to a zoo?', 'Does it have more than four legs?', 'Is it cute or terrifying?',
    'Would it win a fight with a cat?', 'Could you ride it?', 'Is it awake at night?', 'Is it extinct?',
])
add('guess-it:brands', [
    'Do you have something from them on you right now?', 'Is it something you eat or drink?', 'Is it an app or a website?',
    'Is it a car brand?', 'Is it older than your parents?', 'Is it Pakistani?', 'Would a teenager wear it?',
    'Is it luxury, or something everyone can afford?', 'Is it American?', 'Have they ever been boycotted?',
    'Does it sell clothes or shoes?', 'Do you pay them every month?',
])
add('guess-it:celebrities', [
    'Is this person alive?', 'Are they Pakistani?', 'Are they a man?', 'Are they an actor?', 'Do they sing?',
    'Do they play a sport?', 'Are they a politician?', 'Are they older than 50?', 'Would your mum know them?',
    'Are they famous mostly online?', 'Have they been in a scandal?', 'Are they a cricketer?',
])
add('guess-it:characters', [
    'Are they from a cartoon?', 'Are they from a video game?', 'Are they a villain?', 'Are they human?',
    'Do they have superpowers?', 'Are they from an anime?', 'Are they from a Pakistani drama?', 'Do they talk?',
    'Are they older than 2000?', 'Would a kid have them on a lunchbox?', 'Do they wear a mask or a costume?',
    'Are they from a film series?',
])
add('guess-it:everyday-items', [
    'Would you find it in a kitchen?', 'Could it fit in your pocket?', 'Does it need electricity?', 'Is it wearable?',
    'Would it survive the washing machine?', 'Could you hurt someone with it?', 'Would airport security stop you with it?',
    'Does it cost more than lunch?', 'Do you use it every day?', 'Is it bigger than a cat?', 'Does it make a sound?',
    'Could you sit on it?', 'Would a baby put it in its mouth?', 'Is it in this room right now?',
])
add('guess-it:food', [
    'Is it sweet?', 'Is it spicy?', 'Do you eat it with your hands?', 'Is it a drink?', 'Would you eat it at breakfast?',
    'Is it street food?', 'Is it Pakistani?', 'Is it fried?', 'Does it have meat in it?', 'Would you find it at a wedding?',
    'Is it a fast-food item?', 'Is it from a cartoon or a film?', 'Could you make it at home?', 'Is it served hot?',
])
add('guess-it:gaming', [
    'Is it a game, not a character?', 'Is it a character?', 'Is it a console or a piece of hardware?',
    'Is it on mobile?', 'Is it a shooter?', 'Is it older than 2010?', 'Is it free to play?', 'Is it Nintendo?',
    'Can you play it online with friends?', 'Is it a meme?', 'Is it from a famous series?', 'Have you played it?',
])
add('guess-it:history', [
    'Did it happen before 1947?', 'Did it happen in Pakistan or India?', 'Was it a war or a battle?',
    'Was it an invention or a discovery?', 'Did it happen in your lifetime?', 'Was anyone killed?',
    'Is it in the school textbook?', 'Did it happen in space?', 'Was it a sporting moment?',
    'Did it change a country\'s borders?', 'Did it happen in Europe?', 'Is there a famous film about it?',
])
add('guess-it:jobs', [
    'Do you need a degree for it?', 'Do you work outdoors?', 'Do you wear a uniform?', 'Do you work at night?',
    'Do you work with your hands?', 'Does it pay more than a doctor?', 'Do you deal with customers all day?',
    'Would your parents be proud?', 'Is it dangerous?', 'Do you work for the government?', 'Could a robot do it soon?',
    'Do you drive for it?', 'Is it a job you can do from home?', 'Do people tip you?',
])
add('guess-it:places', [
    'Is it in Pakistan?', 'Is it a city?', 'Is it a country?', 'Is it a building or a landmark?', 'Is it in Asia?',
    'Is it near the sea?', 'Is it cold there?', 'Have you been there?', 'Is it a religious place?',
    'Could you get there by car from here?', 'Is it a place in a film or a game?', 'Is it famous for food?',
])
add('guess-it:sports-moments', [
    'Is it cricket?', 'Is it football?', 'Did Pakistan win?', 'Did it happen in a final?', 'Was it after 2010?',
    'Was it a scandal or a fight?', 'Was it an Olympic moment?', 'Did one player make it happen?',
    'Did it break a record?', 'Was it a huge upset?', 'Is there a meme about it?', 'Did it happen in a World Cup?',
])
add('odd-one-out', [
    'Where would you find it?', 'Who would want one?', 'What does it remind you of?', 'What colour do you picture?',
    'When did you last see one?', 'How does it feel to hold?', 'What sound goes with it?',
    'Which friend here would love it?', 'Morning thing or night thing?', 'What would your mum say about it?',
    'Describe its texture in one word.', 'Is it more fun alone or with people?',
])
add('odd-one-out-number', [
    'What does it let you do?', 'How does it feel to have it?', 'Who here would it suit?',
    'Would you brag about it or hide it?', 'What would your parents say?', 'What\'s your weekend like with it?',
    'What does it rule out?', 'Good problem or bad problem?',
])

ids = [p['id'] for p in P]
assert len(ids) == len(set(ids)), 'duplicate ids'
out = {'version': 2, 'prompts': P}
for path in ['./content/packs/prompts.json', './app/assets/content/prompts.json']:
    json.dump(out, open(path, 'w'), indent=2, ensure_ascii=False)
from collections import Counter
print(len(P), Counter(p['scope'] for p in P))
