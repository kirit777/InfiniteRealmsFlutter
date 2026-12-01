import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GameLanguage {
  english,
  hinglish,
}

class AppStrings {
  AppStrings._();

  static const String _prefKey = 'infinite_realms_lang_v1';
  static final ValueNotifier<GameLanguage> languageNotifier =
      ValueNotifier<GameLanguage>(GameLanguage.english);

  static GameLanguage get current => languageNotifier.value;
  static bool get isHinglish => current == GameLanguage.hinglish;

  static Future<void> loadSavedLanguage() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? code = prefs.getString(_prefKey);
    if (code == 'hinglish') {
      languageNotifier.value = GameLanguage.hinglish;
    } else {
      languageNotifier.value = GameLanguage.english;
    }
  }

  static Future<void> setLanguage(GameLanguage lang) async {
    languageNotifier.value = lang;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefKey,
      lang == GameLanguage.hinglish ? 'hinglish' : 'english',
    );
  }

  static String tr(String key) {
    final Map<String, String> table = isHinglish ? _hinglish : _english;
    return table[key] ?? _english[key] ?? key;
  }

  static const Map<String, String> _english = {
    'app_title': 'INFINITE REALMS',
    'app_subtitle': 'Open-World Survival Adventure',
    'realm_name': 'Realm Name',
    'world_seed': 'Deterministic World Seed',
    'enter_world': 'START NEW EXPEDITION',
    'continue_world': 'CONTINUE',
    'delete_save': 'Delete Slot',
    'save_slots_header': 'REALM SAVE SLOTS',
    'slot_label': 'SLOT',
    'empty_save_slot': 'Empty Slot — Ready for New World',
    'target_slot_label': 'Target Save Slot',
    'language': 'Language',
    'settings': 'SETTINGS',
    'loading_world': 'GENERATING INFINITE TERRAIN...',
    'loading_tip':
        'Tip: Craft a Campfire & Workbench early to smelt ores and forge steel gear.',
    'paused': 'GAME PAUSED',
    'resume': 'RESUME EXPEDITION',
    'save_game': 'SAVE PROGRESS NOW',
    'game_saved': 'Expedition saved successfully!',
    'replay_guide': 'REPLAY CONTROLS GUIDE',
    'exit_menu': 'SAVE & EXIT TO MENU',
    'bag': 'BAG',
    'craft': 'CRAFT',
    'build': 'BUILD',
    'quests': 'QUESTS',
    'hero': 'HERO',
    'run': 'RUN',
    'dodge': 'DODGE',
    'strike': 'STRIKE',
    'place': 'PLACE',
    'bow': 'BOW',
    'defeated_title': 'YOU WERE DEFEATED',
    'defeated_desc':
        'Your gear remains intact. Respawn at the Origin Sanctuary to continue.',
    'respawn_btn': 'RESPAWN AT SANCTUARY',
    'master_vol': 'Master Volume',
    'sfx_vol': 'Combat & Action SFX',
    'bgm_vol': 'Ambient Music Volume',
    'mute_all': 'Mute All Audio',
    'audio_pack_status': 'Offline Custom Audio Pack (assets/audio/)',
    'tutorial_reset': 'Replay First-Time Spotlight Guide',
    'tut_1_tag': '1 / 5  •  MOVEMENT WHEEL',
    'tut_1_title': 'Move in Any Direction',
    'tut_1_desc':
        'Drag this wheel to explore the infinite world in 360° (or use WASD / Arrow keys).',
    'tut_2_tag': '2 / 5  •  COMBAT, BUILDING & NPCS',
    'tut_2_title': 'Strike, Shoot, Build & Trade',
    'tut_2_desc':
        'Use STRIKE (J) & BOW (K) to fight or gather, BUILD (B) to construct bases, and talk to NPCs.',
    'tut_3_tag': '3 / 5  •  VITALS, QUESTS & STATS',
    'tut_3_title': 'Track HP, Quests & Hero Stats',
    'tut_3_desc':
        'Tap the Quest bar below your vitals to claim rewards, or tap your Level to inspect Hero Stats.',
    'tut_4_tag': '4 / 5  •  TIME, SETTINGS & GUIDE',
    'tut_4_title': 'Day/Night Cycle & Settings',
    'tut_4_desc':
        'Beasts sleep at night (Zzz). Switch English/Hinglish or adjust audio anytime in Settings.',
    'tut_5_tag': '5 / 5  •  WORLD ATLAS RADAR',
    'tut_5_title': 'Tap Mini-Map for Full World Atlas',
    'tut_5_desc':
        'Tap the radar to open the full World Atlas, view landmarks, and recall to Origin Sanctuary.',

    // NPC Dialogues & Actions
    'open_quest_journal': 'OPEN QUEST JOURNAL',
    'farewell': 'FAREWELL',
    'npc_elder_title': 'Sanctuary Chronicler',
    'npc_elder_line1':
        'Welcome to the Infinite Realms, traveler. Every horizon holds untouched biomes, ancient runic monoliths, and subterranean vaults.',
    'npc_elder_line2':
        'Gather timber and stone, forge strong steel at your workbench, and check your Quest Journal to claim rewards as you conquer the wilds!',
    'npc_mira_title': 'Wandering Outfitter',
    'npc_mira_line1':
        'Fresh supplies from across the seven ridges! Trade your hard-earned gold or sell spare ore and timber.',
    'npc_kael_title': 'Frontier Warden',
    'npc_kael_line1':
        'Wolves and boars sleep under the stars, but bandits and biome bosses prowl relentlessly. Keep your bow strung and build walls around your camp!',

    // Quests & Achievements Screen
    'quest_journal_title': 'CHRONICLES & QUEST JOURNAL',
    'main_storyline': 'MAIN STORYLINE',
    'side_quests_bounties': 'SIDE QUESTS & BOUNTIES',
    'reward_prefix': 'Reward',
    'completed_tag': 'COMPLETED',
    'claim_reward_btn': 'CLAIM REWARD',
    'claim_tag': 'CLAIM!',

    // Backpack, Crafting, Chest & Merchant Screens
    'backpack_title': 'ADVENTURER BACKPACK & GEAR',
    'drag_organize_hint': 'Drag slots to organize',
    'equipped_gear': 'EQUIPPED GEAR',
    'empty_slot': 'Empty Slot',
    'select_slot_hint':
        'Select an item slot to inspect stats, durability, and actions.',
    'equip_gear_btn': 'EQUIP GEAR',
    'place_world_btn': 'PLACE IN WORLD',
    'consume_btn': 'CONSUME',
    'discard_btn': 'DISCARD 1',
    'crafting_title': 'SURVIVAL CRAFTING & COOKING',
    'craft_btn': 'CRAFT',
    'merchant_sell_header': 'SELL BACKPACK ITEMS (TAP)',
    'your_gold': 'Your Gold',
    'chest_title': 'REINFORCED STORAGE CHEST',
    'tap_transfer_hint': 'Tap any item to transfer',
    'backpack_store_header': 'YOUR BACKPACK (TAP TO STORE)',
    'chest_vault_header': 'CHEST VAULT (TAP TO TAKE)',

    // World Map & Character Stats Screens
    'world_atlas_title': 'WORLD ATLAS',
    'region_label': 'REGION',
    'coordinates_label': 'Coordinates',
    'biome_key': 'BIOME KEY',
    'discovered_landmarks': 'DISCOVERED LANDMARKS',
    'landmarks_empty_hint':
        'Activate Runic Monoliths across the wilderness to record landmarks here.',
    'recall_sanctuary_btn': 'RECALL TO ORIGIN SANCTUARY',
    'hero_stats_title': 'HERO ATTRIBUTES & ACHIEVEMENTS',
    'adventurer_level': 'ADVENTURER LEVEL',
    'expedition_records': 'EXPEDITION RECORDS',
    'realm_achievements': 'REALM ACHIEVEMENTS',
    'demolish_btn': 'DEMOLISH',
  };

  static const Map<String, String> _hinglish = {
    'app_title': 'INFINITE REALMS',
    'app_subtitle': 'Open-World Survival Adventure (Hinglish)',
    'realm_name': 'Duniya Ka Naam (Realm Name)',
    'world_seed': 'World Seed Number',
    'enter_world': 'NAYI YATRA SHURU KAREIN',
    'continue_world': 'CHALAYEIN',
    'delete_save': 'Slot Delete Karein',
    'save_slots_header': 'SAVED DUNIYAEIN (3 SLOTS)',
    'slot_label': 'SLOT',
    'empty_save_slot': 'Khaali Slot — Nayi Duniya Bana Sakte Hain',
    'target_slot_label': 'Naya Game Kis Slot Mein Save Karein',
    'language': 'Bhasha (Language)',
    'settings': 'SETTINGS & AUDIO',
    'loading_world': 'NAYI DUNIYA BAN RAHI HAI...',
    'loading_tip':
        'Tip: Jaldi se Campfire aur Workbench banao taaki khana paka sako aur iron tools bana sako.',
    'paused': 'GAME RUKA HUA HAI',
    'resume': 'KHEL JAARI RAKHEIN',
    'save_game': 'ABHI SAVE KAREIN',
    'game_saved': 'Game safely save ho gaya hai!',
    'replay_guide': 'CONTROLS GUIDE PHIR DEKHEIN',
    'exit_menu': 'SAVE KARKE MAIN MENU JAYEIN',
    'bag': 'BAG',
    'craft': 'BANAO',
    'build': 'GHAR',
    'quests': 'MISSION',
    'hero': 'HERO',
    'run': 'BHAGO',
    'dodge': 'BACHO',
    'strike': 'MAARO',
    'place': 'LAGAO',
    'bow': 'TEER',
    'defeated_title': 'AAP HAAR GAYE!',
    'defeated_desc':
        'Aapka saara saaman surakshit hai. Origin Sanctuary par wapas respawn karein.',
    'respawn_btn': 'SANCTUARY MEIN WAPAS AAYEIN',
    'master_vol': 'Master Awaaz (Volume)',
    'sfx_vol': 'Action & Fight Sound Effects',
    'bgm_vol': 'Background Music Volume',
    'mute_all': 'Saari Awaaz Band Karein (Mute)',
    'audio_pack_status': 'Offline Custom Audio Files (assets/audio/)',
    'tutorial_reset': 'Controls Spotlight Guide Phir Se Chalayein',
    'tut_1_tag': '1 / 5  •  MOVEMENT WHEEL',
    'tut_1_title': 'Kisi Bhi Disha Mein Chalein',
    'tut_1_desc':
        'Is wheel ko drag karke infinite duniya mein kahin bhi ghoomein (ya keyboard par WASD dabayein).',
    'tut_2_tag': '2 / 5  •  FIGHT, BUILDING & NPCS',
    'tut_2_title': 'Maaro, Teer Chalao, Ghar Banao',
    'tut_2_desc':
        'Ped kaatne ya dushmano se ladne ke liye MAARO (J) aur TEER (K) dabayein. GHAR (B) se apna base banayein.',
    'tut_3_tag': '3 / 5  •  HEALTH, MISSION & STATS',
    'tut_3_title': 'HP, Bhookh, Pyaas aur Mission',
    'tut_3_desc':
        'Bhookh (HNG) aur Pyaas (THR) zero mat hone dein. Mission bar par tap karke inaam claim karein.',
    'tut_4_tag': '4 / 5  •  DIN/RAAT & SETTINGS',
    'tut_4_title': 'Din/Raat Cycle aur Bhasha Badlein',
    'tut_4_desc':
        'Raat ko janwar sote hain (Zzz). Upar Settings icon se English/Hinglish ya volume kabhi bhi badlein.',
    'tut_5_tag': '5 / 5  •  WORLD ATLAS RADAR',
    'tut_5_title': 'Poora Naksha Dekhne Ke Liye Tap Karein',
    'tut_5_desc':
        'Is mini-map par tap karke bada World Map kholein aur Sanctuary wapas teleport karein.',

    // NPC Dialogues & Actions
    'open_quest_journal': 'MISSION DIARY KHOLEIN',
    'farewell': 'ALVIDA (BAND KAREIN)',
    'npc_elder_title': 'Sanctuary Ka Gyani',
    'npc_elder_line1':
        'Infinite Realms mein swagat hai, musafir! Har disha mein naye ilake, purane Runic Monoliths aur gupt gufayein chhupi hain.',
    'npc_elder_line2':
        'Lakdi aur patthar ikattha karo, workbench par majboot hathiyar banao, aur Mission Diary se apne inaam claim karo!',
    'npc_mira_title': 'Ghumantu Saudagar',
    'npc_mira_line1':
        'Saat pahadon ke paar se taaza maal aaya hai! Apna gold kharch karke zaroori saaman lo ya faltu lakdi-patthar becho.',
    'npc_kael_title': 'Sarhad Ka Rakshak',
    'npc_kael_line1':
        'Bhediye aur jungli suar raat mein sote hain, par daku aur bade Boss har waqt ghoomte hain. Apna dhanush taiyar rakho aur camp ke chaaron taraf deewar banao!',

    // Quests & Achievements Screen
    'quest_journal_title': 'KAHANI AUR MISSION DIARY',
    'main_storyline': 'MUKHYA KAHANI (MAIN STORY)',
    'side_quests_bounties': 'SIDE MISSIONS AUR INAAM',
    'reward_prefix': 'Inaam',
    'completed_tag': 'POORA HUA',
    'claim_reward_btn': 'INAAM LEIN',
    'claim_tag': 'INAAM LO!',

    // Backpack, Crafting, Chest & Merchant Screens
    'backpack_title': 'MUSAFIR KA BAG AUR HATHIYAR',
    'drag_organize_hint': 'Slots drag karke set karein',
    'equipped_gear': 'PEHNA HUA SAAMAN',
    'empty_slot': 'Khaali Slot',
    'select_slot_hint':
        'Stats, durability aur action dekhne ke liye kisi item par tap karein.',
    'equip_gear_btn': 'PEHNEIN (EQUIP)',
    'place_world_btn': 'ZAMEEN PAR LAGAYEIN',
    'consume_btn': 'KHAYEIN / PIYEIN',
    'discard_btn': '1 PHENK DEIN',
    'crafting_title': 'CRAFTING AUR KHANA PAKANA',
    'craft_btn': 'BANAO',
    'merchant_sell_header': 'BAG KA SAAMAN BECHEIN (TAP)',
    'your_gold': 'Aapka Gold',
    'chest_title': 'MAJBOOT STORAGE TIJORI',
    'tap_transfer_hint': 'Transfer karne ke liye item par tap karein',
    'backpack_store_header': 'AAPKA BAG (RAKHNE KE LIYE TAP)',
    'chest_vault_header': 'TIJORI (NIKALNE KE LIYE TAP)',

    // World Map & Character Stats Screens
    'world_atlas_title': 'POORI DUNIYA KA NAKSHA',
    'region_label': 'ILAKA',
    'coordinates_label': 'Coordinates',
    'biome_key': 'ILAKON KI PEHCHAN',
    'discovered_landmarks': 'KHOJE GAYE LANDMARKS',
    'landmarks_empty_hint':
        'Jungle mein Runic Monoliths ko chhookar unhe yahan record karein.',
    'recall_sanctuary_btn': 'ORIGIN SANCTUARY WAPAS TELEPORT KAREIN',
    'hero_stats_title': 'HERO KI TAAQAT AUR ACHIEVEMENTS',
    'adventurer_level': 'MUSAFIR LEVEL',
    'expedition_records': 'YATRA KE RECORDS',
    'realm_achievements': 'REALM ACHIEVEMENTS',
    'demolish_btn': 'TODEIN',
  };
}