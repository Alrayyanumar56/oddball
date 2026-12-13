// Rewrites content/packs/prompts.json (and the bundled app copy) from the lists below.
// Run from the repo root:  node content/generate_prompts.mjs
// Style: short, spoken questions a friend would actually ask the holder of a secret:
// what could you buy, what is your life like at this number, compare it to something known.
import fs from 'node:fs';

const P = [];
const add = (scope, texts, { regions = ['*'], locale = 'en', tier = 'normal', family = true } = {}) => {
  for (const t of texts) {
    const slug = t.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 48).replace(/^-+|-+$/g, '');
    P.push({ id: `prompt-${scope.replace(':', '-')}-${slug}`, scope, text: t, tier, regions, locale, familySafe: family });
  }
};
const PKIN = { regions: ['PK', 'IN'] };
const PK = { regions: ['PK'] };
const UR = { regions: ['PK', 'IN'], locale: 'ur-Latn' };

// Works for any number theme: structure questions and "if this number were..." questions.
add('number', [
  'How many digits is it?', 'Is it a round number?', 'Is it odd or even?', 'Does it end in a zero?',
  'Is it a meme number?', 'Is it negative?', 'Is it smaller than 1?', 'Is it in the hundreds?',
  'Is it above 1,000?', 'Is it divisible by five?', 'Do its digits add up to under 10?',
  'Could you say it in one breath?', 'Has it ever been a cricket score?', 'Would it look good on a jersey?',
  'Is it bigger than the year you were born?', 'If it was your exam mark, would your parents be happy?',
  'If it was your phone battery, would you panic?', 'If this many people showed up, is it a party?',
  'Could you count to it before the round ends?', 
]);

add('money', [
  'What does your life look like with this much?', 'If it hit your account now, how happy are you?',
  'Could you keep Netflix running on it?', 'Could you buy a PS5 with it?', 'Could you buy the phone in your hand?',
  'Could you buy a Birkin with it?', 'How many coffees is it?', 'Could you take everyone here out for dinner?',
  'Could you carry it in small notes in a backpack?', 'Would it be a fair wedding gift, or an insult?',
  'How many zeros does it have?', 'Could you quit your job and live off it?', 'Could you buy a second-hand car?',
  'Could you buy a house with it?', 'Could you buy a plane ticket abroad?', 'Would you still fly economy?',
  'Is it more than a year of uni fees?', 'Would your bank call you about it?', 'How long does a normal person take to earn it?',
  'Could you buy a football club?', 'Would you tell your mum or hide it?',
  'What would you do for your friend\'s birthday with it?', 'Could you pay your rent for a year?',
  'Would it make the news?', 'Is it more than you have right now?',
]);
add('money', [
  'How many plates of biryani is it?', 'Could you buy a goat for Eid?',   'Is it a good Eidi or a rude one?', 'Could you pay a month of rent in Karachi?', 'Could you pay one month of uni fees?',
], PKIN);
add('money', ['Could you buy a plot in DHA?', 'Could you buy a Honda 70?', 'Could you buy a flat in Islamabad?'], PK);
add('money', [
  'Kya is se ek plate biryani aa jayegi?', 'Ammi ko batao ge ya chupao ge?', 'Is mein Netflix chal jayega?',
  'Shaadi pe shagun mein itna doge?', 'Is se ek mahine ka kiraya nikal jayega?',
], UR);

add('salary', [
  'What\'s your living situation on this?', 'Do you still live with your parents?', 'Could you afford rent on your own?',
  'What car is parked outside?', 'Do you check prices before ordering?', 'Who pays when the group goes out?',
  'Could you buy a Tesla after a year of saving?', 'How many years until you could buy a house?',
  'Would a bank give you a car loan?', 'Do you fly economy or business?', 'Could you pay for your own wedding?',
  'Is it a desk job?', 'Do you wear a uniform to work?', 'Do you need a side hustle?',
  'Would your parents brag about it?', 'Would you quit tomorrow if your boss shouted?', 'Do you take Uber or the bus?',
  'Could you retire in ten years?', 'Is it more than a doctor makes?', 'Could you support your whole family?',
  'What does your Friday night cost?', 'How many Netflix accounts could you run?', 'Is it enough to buy a football club?',
])
add('salary', [
  'Would the aunties approve the rishta?', 'Do you have a driver, or are you the driver?', 'Could you buy a Honda Civic in a year?',
], PKIN);
add('salary', [
  'Is tankhwah mein ghar ka kharcha chal jata hai?', 'Kya tum abhi bhi Ammi ke ghar rehte ho?', 'Rishta aa sakta hai is tankhwah pe?',
], UR);

add('age', [
  'Are you older than TikTok?', 'Are you older than the iPhone?', 'Are you older than Taylor Swift?',
  'Are you older than Ronaldo?', 'Were you alive for the 2011 World Cup?', 'Did you ever own a Nokia 3310?',
  'Do you know what a floppy disk is?', 'Would it be weird to be in my class?', 'Can you vote?',
  'Could you have kids already?', 'Do you have grandchildren?', 'School, uni or work?',
  'Are you in the prime of your life?', 'What do your knees say about stairs?', 'What\'s your bedtime?',
  'Do your digits add up to under 7?', 'Is your age a prime number?', 'Is it more than 30?',
  'Do you remember when Cartoon Network was good?', 'Do people give you their seat on the bus?',
  'Are you younger than your boss?',
]);
add('age', [
  'Do people call you uncle?', 'Have you done matric yet?', 'Do you still get Eidi?', 'Are you older than Babar Azam?',
  'Were you alive when we won the 1992 World Cup?',
], PKIN);
add('age', ['Log tumhe bhai bulate hain ya uncle?', 'Ammi se ab bhi daant parti hai?', 'Abhi tak school jaate ho?'], UR);

add('weight', [
  'Could I carry you up the stairs?', 'Would a plastic chair survive you?', 'Could a strong wind blow you away?',
  'Would you float in a pool?', 'Could you ride a bicycle without breaking it?', 'Could a pigeon carry you?',
  'Would you break a bathroom scale?', 'Is it heavier than you in real life?', 'Could you carry it in one hand?',
  'Could you curl it ten times?', 'Could you bench press it?', 'Would it fit in a school bag?',
  'Is it a newborn\'s weight?', 'Is it a man\'s weight or a woman\'s?', 'Would you survive a trampoline?',
  'Could you throw it?', 'How many of you make one car?', 'Would the lift let you in?',
  'How many dumbbells is it?', 'Is it heavier than a laptop?', 'Would a seesaw lift me or you?',
]);
add('weight', ['How many of you fit in a rickshaw?'], PKIN);
add('weight', ['Could a Honda 70 carry you?'], PK);

// Generic fallback, for custom word packs: questions that work for a thing, a person or a place.
add('guess-it', [
  'Is it real, not made up?', 'Is it older than you?', 'Would your parents know it?', 'Is it famous outside this country?',
  'Is it from a cartoon, a game or a film?', 'Can you touch it?', 'Is it alive, or was it ever?', 'Would you find it at a wedding?',
  'Could you buy it?', 'Is it in this room?',
]);

add('guess-it:animals', [
  'Would you win a fight with it?', 'Would you survive a cage fight with it?', 'Could it live in your house?', 'Would it eat you?',
  'Does it live alone or in a group?', 'How big is it when it\'s grown?', 'Is it in a famous film?', 'Is it extinct?',
  'Does it live in water?', 'Can it fly?', 'Would you see it in Pakistan without a zoo?', 'Is it in a cartoon?',
  'Would you eat it if you were stranded?', 'Could you fit it in a school bag?', 'Is it cute or terrifying?', 'Is it awake at night?',
]);
add('guess-it:brands', [
  'Do you own something from them right now?', 'Is it an app or a thing you hold?', 'About how much does it cost?',
  'Is it Pakistani?', 'Would you wear it to a wedding?', 'Would your dad know it?', 'Is the logo a letter, an animal or a shape?',
  'Would you find it in a mall?', 'Do you pay them every month?', 'Is it older than 2000?', 'Do they sell food?',
  'Is it luxury or for everyone?', 'Is it American?', 'Would a teenager be proud to have it?',
]);
add('guess-it:celebrities', [
  'On 1 to 10, how relevant are they right now?', 'Man or woman?', 'Are they alive?', 'Are they Pakistani?', 'Are they an athlete?',
  'Could you dress up as them?', 'Were they in a film this year?', 'Are they older than 50?', 'Would your mum know them?',
  'Are they more famous on TikTok or on TV?', 'Have they been in a scandal?', 'Would you take a selfie if you met them?',
  'Would you know their voice?', 'Is it a real person or a character?', 'Would they win a fight with you?',
]);
add('guess-it:characters', [
  'Hero or villain?', 'Are they from a cartoon?', 'Are they from a game?', 'Are they from an anime?', 'Are they human?',
  'Do they have a catchphrase?', 'Did you watch them as a kid?', 'Could you dress as them in two minutes?',
  'Do they wear a mask or a cape?', 'Would they win a fight with Batman?', 'Are they on a kid\'s lunchbox?',
  'Are they from a Pakistani show?', 'Would they be fun at a party?', 'Do they have superpowers?',
]);
add('guess-it:everyday-items', [
  'Where would you buy it?', 'About how much does it cost?', 'Could it fit in your pocket?', 'About how much does it weigh?',
  'How many could you hold in your hands?', 'Would you bring it to class?', 'Could you wear it?', 'Would it break if you dropped it?',
  'Does it need electricity or a battery?', 'What\'s it made of?', 'How much would it hurt if I threw it at you?',
  'Is it in this room right now?', 'Would a baby put it in its mouth?', 'Would airport security stop you with it?',
  'What\'s its main use?', 'Do you use it every day?',
]);
add('guess-it:food', [
  'How fast could you finish it with endless supply?', 'Soft and mushy, or crunchy?', 'What colour is it?',
  'Would you want it as your school lunch?', 'Is it sweet?', 'Is it spicy?', 'How many calories, roughly?',
  'Is it a fruit or a vegetable?', 'Is it on a McDonald\'s menu?', 'Does it come in a bottle or a packet?',
  'How would you feel being covered in it?', 'Do you eat it with your hands?', 'Would you eat it at breakfast?',
  'Is it filling on its own?', 'When did you last eat it?', 'Would it be at a wedding?',
]);
add('guess-it:gaming', [
  'Is it a game or a character?', 'Is it a console or hardware?', 'Is it on mobile?', 'Is it a shooter?',
  'Is it older than 2010?', 'Is it free to play?', 'Can you play it with friends online?', 'Did you play it as a kid?',
  'Is it a meme?', 'Does it have a boss fight?', 'Is it Nintendo?', 'Would your parents let you play it?',
  'Could you speedrun it?',
]);
add('guess-it:history', [
  'Did it happen before 1947?', 'Was it a war or a battle?', 'Was it an invention or a discovery?', 'Did it happen in your lifetime?',
  'Did it happen in Pakistan or India?', 'Did it happen in Europe?', 'Was anyone killed?', 'Was it in your school textbook?',
  'Is there a film about it?', 'Did it change a country\'s borders?', 'Would it be a meme today?', 'Did it happen in space?',
]);
add('guess-it:jobs', [
  'How proud would your parents be?', 'Is it a physical job?', 'Would people get angry at you for doing it?', 'What does it pay, roughly?',
  'What are the hours?', 'Would a high schooler dream of it?', 'Do you sell a service or a product?', 'Does society fall apart without it?',
  'Could AI do it soon?', 'How long has this job existed?', 'Do you wear a uniform?', 'Do you work outdoors?',
  'Do you need a degree?', 'Do you work at night?', 'Do people tip you?', 'Could you do it from your bed?',
]);
add('guess-it:places', [
  'Is it in Pakistan?', 'Is it a city or a country?', 'Is it a building or a landmark?', 'Is it in Asia?', 'Is it near the sea?',
  'Is it cold there?', 'Have you been there?', 'Is it a religious place?', 'Is it in a film or a game?', 'Is it famous for food?',
  'Could you drive there from here?', 'Would you go there on a first date?', 'Would your parents let you go alone?',
]);
add('guess-it:sports-moments', [
  'Is it cricket?', 'Is it football?', 'Did Pakistan win?', 'Was it a final?', 'Was it after 2010?', 'Was it a scandal or a fight?',
  'Was it an Olympic moment?', 'Did one player make it happen?', 'Did it break a record?', 'Was it a huge upset?',
  'Is there a meme about it?', 'Would your dad still talk about it?', 'Did someone cry?', 'Was it at a World Cup?',
]);

add('odd-one-out', [
  'Where would you find it?', 'Who would want one?', 'What does it remind you of?', 'What colour do you picture?',
  'When did you last see one?', 'How does it feel to hold?', 'What sound goes with it?', 'Which friend here would love it?',
  'Morning thing or night thing?', 'What would your mum say about it?', 'Describe its texture in one word.',
  'Is it more fun alone or with people?',
]);
add('odd-one-out-number', [
  'What does it let you do?', 'How does it feel to have it?', 'Who here would it suit?', 'Would you brag about it or hide it?',
  'What would your parents say?', 'What\'s your weekend like with it?', 'What does it rule out?', 'Good problem or bad problem?',
]);

const ids = P.map((p) => p.id);
if (new Set(ids).size !== ids.length) {
  const seen = new Set();
  throw new Error('duplicate ids: ' + ids.filter((i) => (seen.has(i) ? true : (seen.add(i), false))).join(', '));
}
const long = P.filter((p) => p.text.length > 70);
if (long.length) throw new Error('too long: ' + long.map((p) => p.text).join(' | '));
const VERSION = 3;
const out = JSON.stringify({ version: VERSION, prompts: P }, null, 2);
for (const path of ['./content/packs/prompts.json', './app/assets/content/prompts.json']) fs.writeFileSync(path, out);
console.log(`prompts: ${P.length}`);
