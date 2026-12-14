// The app's text in English (US), the default for every phone that isn't set to French.
// Words follow the glossary in docs/marketing/fondations.md (section 5) and its tone (section 6):
// one English term per French term, short and concrete, no em dashes.

import type { BuildingType, CalamityKind, Material } from '../rules';
import type { DoneHow, Strings, WillHow } from './fr';
import { shortNum } from './short';

const s = (n: number) => (n === 1 ? '' : 's');

const MAT: Record<Material, { one: string; many: string }> = {
  wood: { one: 'wood', many: 'wood' },
  brick: { one: 'brick', many: 'bricks' },
  marble: { one: 'marble', many: 'marble' },
};
const matName = (m: Material, n: number) => (n === 1 ? MAT[m].one : MAT[m].many);

/** "+3/hr", "+1.5/hr", "0/hr" (already rounded to a tenth). */
const rate = (n: number) => (n > 0 ? `+${n}/hr` : '0/hr');
const signed = (n: number) => (n > 0 ? `+${n}` : '0');

/** "25 min", "1 hr", "1 hr 5 min" (Android's style). */
function minutes(m: number): string {
  if (m < 60) return `${m} min`;
  const h = Math.floor(m / 60);
  const r = m % 60;
  return r === 0 ? `${h} hr` : `${h} hr ${r} min`;
}

/** Where room is short (a row of four choices): "1h 30m". */
function minutesShort(m: number): string {
  if (m < 60 || m % 60 === 0) return minutes(m);
  return `${Math.floor(m / 60)}h ${m % 60}m`;
}

const BUILDING: Record<BuildingType, string> = {
  house: 'House',
  sawmill: 'Sawmill',
  brickworks: 'Brickyard',
  garden: 'Garden',
  brickHouse: 'Brick house',
  villa: 'Villa',
  quarry: 'Marble quarry',
  palace: 'Marble palace',
};

/** The short name inside a sentence: "your house", "a quarry". */
const SHORT: Record<BuildingType, string> = {
  house: 'house',
  sawmill: 'sawmill',
  brickworks: 'brickyard',
  garden: 'garden',
  brickHouse: 'brick house',
  villa: 'villa',
  quarry: 'quarry',
  palace: 'palace',
};

const own = (type: BuildingType | 'floor', floor?: number) => (type === 'floor' ? `floor ${floor}` : `your ${SHORT[type]}`);
const the = (type: BuildingType | 'floor', floor?: number) => (type === 'floor' ? `Floor ${floor}` : `Your ${SHORT[type]}`);
const article = (word: string) => `${/^[aeiou]/i.test(word) ? 'an' : 'a'} ${word}`;
const a = (type: BuildingType) => article(SHORT[type]);
/** "brickyards", "quarries". */
const many = (type: BuildingType) => `${SHORT[type].replace(/y$/, 'ie')}s`;

const TIER = ['Village', 'Town', 'City', 'Empire'];
const tier = (t: number) => TIER[t] ?? '';

const EMBELLISH: Record<string, string> = {
  'Bordures de pierre': 'Stone borders',
  'Fanions sur le rempart': 'Pennants on the wall',
  'Rues pavées': 'Cobbled streets',
  'Fontaine sur la place': 'Fountain in the square',
  'Braseros dans les rues': 'Braziers in the streets',
  'Rempart de pierre': 'Stone wall',
  'Avenues et cyprès': 'Cypress avenues',
  'Bannières sur la tour': 'Banners on the tower',
  'Place de marbre': 'Marble square',
  'Coupoles dorées': 'Golden domes',
};

const CALAMITY_NAME: Record<CalamityKind, string> = {
  fire: 'Rain of fire', sand: 'Sandstorm', quake: 'Earthquake', flood: 'Flood',
};

const DONE: Record<DoneHow, string> = { built: 'built', ready: 'ready', repaired: 'repaired', rebuilt: 'rebuilt' };
const WILL: Record<WillHow, string> = { finished: 'finished', ready: 'ready', repaired: 'repaired', rebuilt: 'rebuilt' };

/** "Your village is now a town." */
const becomes = (t: number) => `Your ${tier(t - 1).toLowerCase()} is now ${article(tier(t).toLowerCase())}`;

export const en: Strings = {
  // --- Formats and names ---------------------------------------------------------------------------
  'fmt.minutes': (m) => minutes(m),
  'fmt.minutesShort': (m) => minutesShort(m),
  'fmt.rate': (n) => rate(n),
  'fmt.amount': (n, up) => shortNum(n, '.', ['K', 'M', 'B'], up),
  'name.mat': (m, n) => matName(m, n),
  'name.building': (type) => BUILDING[type],
  'name.level': (n) => `Level ${n}`,
  'name.tier': (t) => tier(t),
  'name.embellish': (name) => EMBELLISH[name] ?? name,
  'name.floor': (n) => `Floor ${n}`,
  'name.own': (type, floor) => own(type, floor),
  'name.the': (type, floor) => the(type, floor),
  'name.a': (type) => a(type),
  'name.calamity': (kind) => CALAMITY_NAME[kind],

  // --- Gains, states -------------------------------------------------------------------------------
  'gain.spared': 'calamities never touch it',
  'gain.residents': (n) => `+${n} resident${s(n)}`,
  'gain.residentsNow': (n) => `${n} resident${s(n)}`,
  'gain.rateSaid': (n, m) => `${signed(n)} ${matName(m, n)} per hour`,
  'gain.adorns': 'Decorates your city',
  'cost.free': 'free',
  'state.ruin': 'In ruins',
  'state.site': 'Under construction',
  'state.badly': () => 'Badly damaged',
  'state.damaged': () => 'Damaged',
  'state.ok': 'Intact',

  // --- What a focus finished, what it will finish ----------------------------------------------------
  'done.floor': (subject) => `${subject} is built`,
  'done.building': (subject, _type, how) => `${subject} is ${DONE[how]}`,
  'done.brick': (own) => `${own.charAt(0).toUpperCase()}${own.slice(1)} needs one last brick`,
  'done.bricks': (n) => `${n} builds need one last brick`,
  'done.layIt': 'Come lay it.',
  'finish.focusDone': 'Blocking done',
  'finish.lay': 'Lay the last brick',
  'finish.hold': 'Hold',
  'finish.holdSaid': 'Hold to lay the last brick',
  'finish.focusSaid': (n) => `${n} minute${s(n)} of blocking`,
  'done.focus': 'Blocking is over',
  'done.appsOpen': 'Your apps are unblocked.',
  'done.comeSee': 'Come see your city.',
  'will.finish': (subject, _type, how) => `${subject} will be ${WILL[how]} while your apps are blocked.`,
  'will.repairs': 'Everything will be repaired while your apps are blocked.',

  // --- The build in progress, placing ------------------------------------------------------------------
  'site.floor': (n) => `Floor ${n} is under construction`,
  'site.building': (name, how) =>
    `${name} ${how === 'repair' ? 'is being repaired' : how === 'rebuild' ? 'is being rebuilt' : 'is under construction'}`,
  'place.taken': 'This tile is taken.',
  'place.tower': 'This spot belongs to the tower.',
  'place.outside': 'Outside the build area.',
  'place.street': 'That’s a street: build next to it.',
  'place.tapTile': 'Tap an empty tile',
  'place.topFloor': 'At the top of the tower',
  'place.noMaterials': 'Not enough materials.',
  'store.need': (type, more, has) =>
    more > 1 ? `You need ${more} more ${many(type)}.` : has ? `You need one more ${SHORT[type]}.` : `You need ${a(type)}.`,
  'store.full': 'full',
  'place.cannot': 'This build can’t start right now.',
  'place.tip': 'Blocking builds: your build only moves forward while your apps are blocked, now or later.',
  'move.free': 'Free. Nothing is lost.',

  // --- Common buttons ------------------------------------------------------------------------------
  'action.back': 'Back',
  'action.close': 'Close',
  'action.later': 'Later',
  'action.continue': 'Continue',
  'action.done': 'Done',
  'action.skip': 'Skip',
  'action.build': 'Build',
  'action.upgrade': 'Upgrade',
  'action.repair': 'Repair',
  'action.rebuild': 'Rebuild',
  'action.move': 'Move',
  'action.placeHere': 'Place here',
  'action.resume': 'Resume',
  'action.startFocus': 'Block my apps',
  'action.blocksFor': (d) => `Blocks your apps for ${d}`,
  'action.stopBuilding': 'Stop building',
  'action.seeCity': 'See my city',
  'action.block': 'Block 1 hr',
  'action.backToSettings': 'Back to settings',
  'focus.leftSaid': (d) => `${d} of blocking left`,
  'focus.ofSaid': (d) => `${d} of blocking`,
  'queue.full': 'Queue full: block your apps to clear it.',
  'a11y.onOff': (title, on) => `${title}, ${on ? 'on' : 'off'}`,
  'kit.clearSearch': 'Clear search',
  'kit.pillSaid': (text, d) => `${text}, it strikes in ${d} of app time`,

  // --- Home ----------------------------------------------------------------------------------------
  'home.cityError': 'The city won’t start (see adb logcat)',
  'home.focusDone': 'Blocking done.',
  'home.buildCannot': 'This build can’t be started.',
  'home.buildWaits': 'The build waits until you block your apps.',
  'home.noFit': 'It doesn’t fit here.',
  'home.upgradeCannot': 'This upgrade can’t be started.',
  'home.upgradeWaits': 'The upgrade waits until you block your apps.',
  'home.stopWhere': (subject, d) => ` ${subject}: ${d} left.`,
  'home.stopped': 'Blocking stopped. Nothing is lost.',
  'hud.recapSaid': (threat, mats, open) =>
    `Threat ${threat} of 100, ${mats}. ${open ? 'Close the city summary' : 'See what your city earns'}`,
  'hud.tierSaid': (name, pop, next) =>
    `${name}, ${next != null ? `${pop}/${next} residents` : `${pop} resident${s(pop)}`}. See tiers`,
  'hud.away': 'While you were away',
  'hud.buildSaid': (n) => (n > 0 ? `Build, ${n} build${s(n)} queued` : 'Build'),
  'hud.recenter': 'Back to the tower',

  // --- Build ---------------------------------------------------------------------------------------
  'build.close': 'Close Build',
  'build.queueSaid': (n, d) => `${n} build${s(n)} queued, ${d} of blocking`,
  'build.markHint': 'Tap a marked building to upgrade it.',
  'build.center': (name) => `${name}, bring to center`,
  'build.embellish': (now, floor, name) =>
    (now ? `Your city gets ${name.toLowerCase()}` : `Floor ${floor}: ${name.toLowerCase()}`),
  'build.rampart': (now, floor) => (now ? 'Pushes the wall back' : `Floor ${floor}: the wall moves back`),
  'build.noRoom': (floor) => (floor != null ? `No room left before floor ${floor}` : 'No room left'),
  'build.levelSub': (n) => `No room left: level ${n}`,
  'build.floorSaid': (n, d, gain, emb) => `Floor ${n}, ${d} of blocking, ${gain}${emb ? `. ${emb}` : ''}`,
  'build.upSub': (has, type) => `${has ? 'on' : 'needs'} ${a(type)}`,
  'build.upSaid': (name, sub, d, gain) => `${name}, ${sub}, ${d} of blocking, ${gain}`,
  'build.said': (name, d, gain) => `${name}, ${d} of blocking, ${gain}`,
  'build.on': (type) => `on ${a(type)}`,
  'build.byUpgrading': (type) => `by upgrading ${a(type)}`,
  'build.atPop': (pop) => `at ${pop} residents`,
  'build.lockedSaid': (name, t, how) => `${name}, available at the ${tier(t)} tier, ${how}`,
  'build.lockedAt': (t) => `${tier(t)} tier`,

  // --- Building card, upgrade, Resume --------------------------------------------------------------
  'building.durability': (hp, max) => `Durability ${hp} of ${max}`,
  'upgrade.lockedTop': (t, pop) => `${tier(t)} tier, at ${pop} residents`,
  'upgrade.top': (type) => `Upgrade ${own(type)}`,
  'upgrade.noMaterials': 'Not enough materials: your workshops make them.',
  'upgrade.needResidents': 'You need more residents: build houses and floors.',
  'upgrade.cannot': 'This building can’t be upgraded right now.',
  'upgrade.tip': 'It upgrades in place: you only pay the difference.',
  'upgrade.levelTip': 'Each level is worth one more workshop, and takes no room.',
  'resume.repairs': 'Repair the city',
  'resume.then': (n) => `Then ${n} more build${s(n)}`,
  'resume.thenSaid': (n, d) => `Then ${n} more build${s(n)}, ${d} of blocking`,

  // --- Focus ---------------------------------------------------------------------------------------
  'focus.live': 'Blocking',
  'focus.until': (hour) => ` · until ${hour}`,
  'focus.noSite': 'No build queued: blocking builds nothing right now',
  'focus.lockedOne': (app) => `${app} blocked`,
  'focus.lockedTwo': (first, second) => `${first} and ${second} blocked`,
  'focus.lockedMany': (n) => `${n} app${s(n)} blocked`,
  'focus.noneLocked': 'No apps blocked',
  'focus.nothingLocked': 'Nothing is blocked',
  'focus.allowUsage': 'Allow usage access',
  'focus.allowOverlay': 'Allow display over other apps',
  'focus.wait': (app) => `${app} can wait`,
  'focus.waitAny': 'This app can wait',
  'focus.reopens': (hour) => `It opens again at ${hour}, when the build ends.`,
  'focus.backSub': (clock) => `${clock} left on the build`,
  'focus.leftOf': (d) => `left of ${d}`,

  // --- The calamity --------------------------------------------------------------------------------
  'omen.coming': 'A calamity is coming',
  'omen.lingers': 'The calamity lingers',
  'omen.sub': (d, again) => `Another ${d} on your apps and it strikes${again ? ' again' : ''}.`,
  'omen.tip': 'Scrolling destroys: every minute on your apps brings it closer. Blocking them drives it away.',
  'omen.turnsAway': 'It turns away',
  'calamity.when': (days) => (days <= 0 ? 'Today' : days === 1 ? 'Yesterday' : `${days} days ago`),
  'card.hits': (when, n) => `${when}, ${n} strikes`,
  'card.ruinedSaid': (n) => `${n} building${s(n)} in ruins`,
  'card.damagedSaid': (n) => `${n} damaged building${s(n)}`,
  'card.lostSaid': (n) => `${n} resident${s(n)} lost`,
  'card.floorsSaid': (n) => `The tower loses ${n} floor${s(n)}`,
  'card.overSaid': (d) => `${d} of app time past your limit`,
  'card.held': 'Your city held strong.',
  'card.turnsAway': 'It turns away',
  'card.turnsAwayRebuild': 'It turns away, your ruins get rebuilt',
  'card.rebuild': 'Rebuild',
  'scene.lightning': 'Lightning strikes your tower',

  // --- Tiers ---------------------------------------------------------------------------------------
  'fete.title': (pop) => `Your city celebrates ${pop} residents`,
  'tier.becomes': (t) => becomes(t),
  'tier.cardTitle': (t) => becomes(t),
  'tier.new': 'New tier',
  'tier.buildA': (type) => `Build ${a(type)}`,
  'tier.upgradeA': (type) => `Upgrade ${a(type)}`,
  'tier.newBuilding': 'new building',
  'tier.tip': 'Tiers follow your residents. House more people to reach the next one.',
  'tier.next': (name) => `Next tier: ${name}`,
  'tiers.title': 'Tiers',
  'tiers.close': 'Close tiers',
  'tiers.popSaid': (pop, next) =>
    (next != null ? `${pop} resident${s(pop)}, next tier at ${next}` : `${pop} resident${s(pop)}, every tier reached`),
  'tiers.start': 'Start',
  'tiers.here': 'you are here',

  // --- The tower sheet: what each floor gives the city, and a preview of it ------------------------------
  'tower.title': 'The tower',
  'tower.floorsSaid': (n, next) =>
    `${n} floor${s(n)}, ${next != null ? `next addition at floor ${next}` : 'every addition is in'}`,
  'tower.hint': 'Tap the next one to see it in your city.',
  'tower.all': 'Your city has them all.',
  'tower.kept': 'A lost floor takes nothing back from your city.',
  'tower.stepSaid': (name, floor, state) => (state === 'hidden'
    ? `An addition to discover, floor ${floor}`
    : `${name}, floor ${floor}${state === 'done' ? ', already in your city' : state === 'next' ? ', next. See it in my city' : ', the one after'}`),
  'tower.atFloor': (n) => `At floor ${n}`,

  // --- City summary ----------------------------------------------------------------------------------
  'recap.title': 'Your city',
  'recap.close': 'Close summary',
  'recap.rateSaid': (n) => `${signed(n)} per hour`,
  'recap.stockSaid': (stock, cap, m) => `${stock} of ${cap} ${matName(m, cap)}`,
  'recap.matsNote': 'It adds up on its own. More workshops, more storage.',
  'recap.floorsSaid': (n) => `${n} floor${s(n)}`,
  'recap.homesNote': 'Houses and floors give them a home.',

  // --- First launch, How it works --------------------------------------------------------------------
  'intro.rule1': 'Block your apps to build.',
  'intro.rule2': 'Scrolling summons the calamity.',
  'intro.start': 'Get started',
  'limit.title': 'Your daily limit',
  'limit.sub': 'How much app time you give yourself each day.',
  'limit.past': 'Past it, a calamity comes your way.',
  'how.title': 'How it works',
  'how.time': 'Time pays',
  'how.timeText': 'Your city earns, even with the app closed.',
  'how.focus': 'Blocking builds',
  'how.focusText': 'A build moves forward while your apps are blocked.',
  'how.scroll': 'Scrolling destroys',
  'how.scrollText': 'Go past your limit and a calamity comes your way.',

  // --- Settings ------------------------------------------------------------------------------------
  'settings.title': 'Settings',
  'settings.close': 'Close settings',
  'settings.myApps': 'My apps',
  'settings.noApps': 'No apps chosen',
  'settings.appsTomorrow': (n) => `, ${n} from tomorrow`,
  'settings.notifsSome': (on, all) => `${on} of ${all} on`,
  'settings.notifsAll': 'All on',
  'settings.notifsNone': 'All off',
  'settings.plusSub': 'Jewels and your city’s style',
  'settings.plusTrial': (date) => `Trial until ${date}`,
  'settings.plusOn': 'Active',
  'settings.limit': 'Daily limit',
  'settings.limitTomorrow': (next, today) => `${next} from tomorrow. Today it stays ${today}.`,
  'settings.permsSub': (n) => `${n} of 3 allowed`,
  'settings.sounds': 'Sounds',
  'settings.soundsSub': 'Wind, building, calamities',
  'settings.soundsSaid': (on) => `City sounds, ${on ? 'on' : 'off'}`,
  'settings.lock': 'Lock screen',
  'settings.lockSub': 'Your city as wallpaper, updated every visit',
  'settings.lockSaid': (on) => `Your city on the lock screen, ${on ? 'on' : 'off'}`,
  'settings.cancelPlus': 'Cancel subscription',
  'settings.inPlay': 'In Google Play',
  'settings.howSub': 'Time, blocking, scrolling',
  'settings.feedbackSub': 'What you like, what bugs you',
  'settings.privacySub': 'Your city and your apps stay on your phone',
  'settings.devTools': 'Test tools',

  // --- My apps -------------------------------------------------------------------------------------
  'apps.tracked': (n) => `${n} tracked app${s(n)}`,
  'apps.week': (d) => `${d} this week`,
  'apps.loading': 'Loading your apps…',
  'apps.noGuard': 'The app list comes with the next version you install.',
  'apps.noMatch': 'No app by that name.',
  'apps.none': 'No apps found.',
  'apps.sub': 'They draw calamities. You block them to build.',
  'apps.seeMostUsed': 'See your most-used apps',
  'apps.allowUsage': 'Allow usage access to put them at the top.',
  'apps.search': 'Search apps',
  'apps.pick': 'Choose apps',
  'apps.fromTomorrow': 'Tracked from tomorrow',
  'apps.untilTonight': 'Tracked until tonight',
  'apps.trackedSaid': ', tracked',
  'apps.count': (n, changed) => (n
    ? `${n} tracked app${s(n)}${changed ? ' from tomorrow' : ''}`
    : `No tracked apps ${changed ? 'from tomorrow' : 'yet'}`),

  // --- Permissions, notifications ----------------------------------------------------------------------
  'perms.title': 'Permissions',
  'perms.allSet': 'All set.',
  'perms.need': 'Calamity needs them to count and block your apps.',
  'perms.usage': 'Usage access',
  'perms.usageWhy': 'To count the time you spend on your apps.',
  'perms.screenTime': 'Screen Time',
  'perms.screenTimeWhy': 'To count and block your apps. Your screen time stays on your iPhone.',
  'perms.overlay': 'Display over other apps',
  'perms.overlayWhy': 'To bring you back to your city when an app is blocked.',
  'perms.notifs': 'Notifications',
  'perms.notifsWhy': 'For calamities and your finished builds.',
  'perms.allowed': 'Allowed',
  'perms.allow': 'Allow',
  'perms.later': 'You can come back to this in Settings',
  'notifs.title': 'Notifications',
  'notifs.refused': 'Notifications are off',
  'notifs.refusedSub': 'Tap to allow them, or nothing will come through.',
  'notifs.calamities': 'Calamities',
  'notifs.calamitiesSub': 'When a calamity is coming, then when it strikes',
  'notifs.signs': 'Signs',
  'notifs.signsSub': 'Silently, when something stirs on the horizon',
  'notifs.builds': 'Finished builds',
  'notifs.buildsSub': 'When blocking ends with the app closed',

  // --- Feedback, Privacy ---------------------------------------------------------------------------
  'feedback.title': 'Feedback',
  'feedback.thanks': 'Thanks! We read every message.',
  'feedback.rating': 'Your rating',
  'feedback.scale': '1: not for me. 5: love it.',
  'feedback.words': 'In a few words',
  'feedback.placeholder': 'What you like, what bugs you, what’s missing',
  'feedback.failed': 'Not sent. Check your connection and try again.',
  'feedback.later': 'Sending comes with the next version.',
  'feedback.sending': 'Sending…',
  'feedback.send': 'Send',
  'privacy.title': 'Privacy',
  'privacy.stays': 'Stays on your phone',
  'privacy.staysSub': 'Your city, your tracked apps, your screen time.',
  'privacy.stats': 'Anonymous stats',
  'privacy.statsSub': 'What you do in the game and crash reports, without your name, to make Calamity better.',
  'privacy.feedback': 'Your feedback only leaves your phone if you send it.',
  'privacy.readAll': 'Read the full policy',

  // --- Calamity+ (dormant, PLUS_FOR_SALE) -----------------------------------------------------------
  'plus.close': 'Close Calamity+',
  'plus.houseTitle': 'Your first house is built',
  'plus.houseSub': 'With Calamity+, give your city a style of its own.',
  'plus.villeSub': 'Give it some character with Calamity+.',
  'plus.settingsTitle': 'Make your city yours',
  'plus.settingsSub': 'The whole game stays free. Calamity+ adds jewels.',
  'plus.perYear': (price) => `${price} / year`,
  'plus.perMonth': (price) => `${price} / month`,
  'plus.forLife': (price) => `${price} for life`,
  'plus.termsLifetime': (price) => `${price} once, for good. No subscription.`,
  'plus.everyYear': 'per year, renews every year',
  'plus.everyMonth': 'per month, renews every month',
  'plus.cancel': 'Cancel anytime in Google Play',
  'plus.termsTrial': (date, price, every, cancel) =>
    `Free until ${date}, then ${price} ${every}. ${cancel}, even during the trial.`,
  'plus.terms': (price, every, cancel) => `${price} ${every}. ${cancel}.`,
  'plus.active': 'Active. Thanks for supporting Calamity.',
  'plus.lifetimeThanks': 'For life. Thanks for supporting Calamity.',
  'plus.trialUntil': (date) => `Free trial until ${date}.`,
  'plus.renews': (date) => `Renews on ${date}.`,
  'plus.until': (date) => `Until ${date}, no renewal.`,
  'plus.isOn': 'Calamity+ is active',
  'plus.manage': 'Manage subscription',
  'plus.subscribe': 'Subscribe',
  'plus.try': (days) => `Try it for ${days} days`,
  'plus.buy': 'Buy',
  'plus.bilanSaid': (houses, floors, pop) => `Your city: ${houses} houses, ${floors} floors, ${pop} residents`,
  'plus.workshop': 'The jewel workshop',
  'plus.workshopSub': 'One more building, and it makes jewels',
  'plus.tower': 'Your tower’s style',
  'plus.towerSub': 'Other towers, paid in jewels',
  'plus.cachet': 'Your city’s style',
  'plus.cachetSub': 'Buildings, gardens, roads and walls the way you like',
  'plus.wait': 'One moment…',
  'plus.thenPerYear': (price) => `then ${price} per year`,
  'plus.loading': 'Loading offers…',
  'plus.closed': 'Purchases aren’t open yet.',
  'plus.failed': 'That didn’t work. Check your connection and try again.',
  'plus.none': 'No Calamity+ purchase on this Google account.',
  'plus.free': 'Continue for free',
  'plus.restore': 'Restore purchases',
};
