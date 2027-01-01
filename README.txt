GABRIEL'S OFFICE QUEST  -  Godot 4 (3D, Android)
=================================================

PAANO BUKSAN SA PC
1. I-download ang Godot 4.3 (o mas bago, "Standard" version) sa godotengine.org  (~100 MB lang).
2. Buksan ang Godot > Import > piliin ang project.godot sa folder na ito.
3. Pindutin ang F5 para i-play.
   PC controls: WASD = lakad, arrow keys = ikot ng camera, E = kausapin.
   Sa Fiber Mission: W/Up = gas, S/Down = preno/atras, A D / Left Right = manibela,
   SHIFT = turbo, E = aksyon (kunin ang ladder, umakyat, mag-install,
   sumakay sa multicab).

PAANO I-EXPORT SA ANDROID (APK)
1. Mag-install ng JDK 17 at Android Studio (para sa Android SDK).
2. Godot: Editor > Manage Export Templates > Download and Install.
3. Godot: Editor > Editor Settings > Export > Android: ilagay ang
   Java SDK Path at Android SDK Path (at debug keystore kung hinihingi).
4. Project > Export > Add... > Android > i-click ang Export Project (.apk).
5. I-copy ang APK sa phone at i-install. (Naka-landscape na ang laro.)
   NOTE: Ang totoong APK na gamit sa phone ay ginagawa ng GitHub Actions
   (.github/workflows/main.yml) tuwing may bagong push sa main branch.
   Gumagamit ito ng gradle build + ApkUpdater plugin + fixed keystore
   (tingnan ang AUTO-UPDATE sa baba).

AUTO-UPDATE (Check for Updates)
- Kapag GREEN ang build sa GitHub Actions (branch main), awtomatikong gumagawa
  ito ng GitHub Release (tag: v1.0.<run number>) na may APK na nakalagay.
- Sa phone: tuwing bubuksan ang app, tahimik na tinitignan ang latest release.
  Kapag may bagong version, lalabas ang "MAY BAGONG UPDATE!" window. Pindutin
  ang "I-UPDATE NGAYON" -> magda-download ang app ng APK -> lalabas ang Android
  installer -> pindutin ang INSTALL. Pwede ring pindutin ang "I-check ang Update"
  sa main menu (magiging "May Update! vX.X.X" kapag may bago).
- Unang beses lang: papayagan ang "Install unknown apps" para sa Gabriel's
  Office Quest (kusang magbubukas ng Settings ang app kapag kailangan).
- IMPORTANTE (unang update lang): dati ay random debug keystore ang ginagamit
  sa bawat build, kaya iba-iba ang signing key. Ngayon ay fixed na ang key
  (android/keystore/gabriel.keystore). Sa unang update, kung lumabas ang
  "App not installed", i-uninstall muna ang LUMANG app at i-install ang bagong
  APK mula sa app o sa GitHub Releases. Pagkatapos nito, tuloy-tuloy na ang
  update nang hindi nawawala ang progress.
- Sa PC: ang "I-check ang Update" ay nagbubukas lang ng release page sa browser.
- Version: ang version code ay ang GitHub Actions run number (hal. v1.0.14),
  kaya laging mas mataas ang bagong release kaysa sa naunang naka-install.
- Huwag palitan ang android/keystore/gabriel.keystore (alias: gabriel,
  password: gabriel123) para pare-pareho ang signing key ng lahat ng release.
- Files: scripts/updater.gd (update window + download),
  android/overlay/src/com/godot/game/ApkUpdaterPlugin.java (Android installer plugin),
  tools/prepare_android_build.gd (inihahanda ang Godot Android build template),
  .github/workflows/main.yml (gradle build, version bump, release publish).

PAANO PALITAN ANG LEVELS / GAMIT
- scripts/level_data.gd  -> pangalan ng level, laki ng kwarto, listahan ng gamit.
  Magdagdag lang ng bagong { ... } block para sa bagong level.

FIBER INSTALL MISSION (7 km Multicab Mission)
- Piliin sa main menu ang "FIBER INSTALL - 7 km Multicab Mission".
- Phase 1 (Drive): si Gabriel ay nagmamaneho ng multicab na may ladder sa bubong
  mula sa Fiber Ops Barracks papuntang Brgy. Maharlika - 7 km ang layo.
  W/Up = gas, S/Down = preno/atras, A D / Left Right = manibela,
  SHIFT (o TURBO button) = bumibilis. May gauge sa kanang taas: layo sa susunod
  na hintuan, bilis, at progress.
- Apat na lane ang highway (dalawang lane bawat direksyon). May mga sasakyang
  dumadaan: tricycle, jeepney, bus, van/FX at kotse. Nagmemenor at humihinto
  sila sa pula/berdeng stop light at sa mga sasakyang nasa unahan nila.
  Ingat sa pag-overtake - kapag nabanggo ang sasakyan sa unahan, babagal ka.
- Bawat kilometro (Km 1..7) may crossing na may traffic light, crosswalk,
  stop line, at KM marker sign. Sa Km 7 may welcome arch ng Brgy. Maharlika.
- Pagdating sa trigger ng bawat kilometro, awtomatikong mag-preno at mag-fade
  papunta sa parking bay ng site. May 2 subscriber (A at B) sa bawat site.
- Phase 2 (Work), bawat site:
  1. Lumapit sa multicab, pindutin ang KUNIN ANG LADDER (o E) para makuha sa bubong.
  2. Dalhin ang ladder sa poste at pindutin ang IKASA ANG LADDER.
  3. Pindutin ang UMAKYAT SA POSTE, umakyat hanggang tuktok.
  4. Sa tuktok: IKABIT ANG FIBER (1.6s) - magiging OK ang poste at may cable papuntang bahay.
  5. Pindutin ang BUMABA, tapos KUNIN ANG LADDER para magamit sa susunod na poste.
  6. Pumunta sa katapat na bahay at pindutin ang IKABIT ANG INTERNET (1.4s) -> FIBER ONLINE!
  (Kailangan may fiber muna ang poste ng bahay bago ito ma-install.)
  7. Kapag online na ang 2 bahay ng site, lumapit sa multicab at pindutin ang
     SUMALANGSAKAY SA MULTICAB (o E) para mag-drive papuntang susunod na kilometro.
     Kusang babalik ang ladder sa bubong ng multicab.
- May gabay na dilaw na arrow papunta sa susunod na gagawin, at checklist sa kaliwang
  taas para sa 2 subscriber ng kasalukuyang site (may total / 14 subscriber).
- Pagkatapos ng 14 na subscriber (Km 7): MISSION COMPLETE! Pwede pang
  "Mag-drive Muli" o bumalik sa Menu.
- Scripts: scripts/multicab.gd (multicab + ladder sa bubong),
  scripts/filipino_vehicles.gd (tricycle, jeepney, bus, van, kotse),
  scripts/fiber_mission.gd (buong mission, kalsada, junction, traffic lights, traffic).

MGA TAO SA OPISINA (NPC)
- Sa OPISINA lang ang 5 staff: Ynah, Olay, Kathy, Noli, at Boss Miguel.
- Sa 2nd floor (3 kwarto):
  * Kwarto 1 - si Alas, naghihimas ng manok na panabong.
  * Kwarto 2 (gitna) - inuman barkada: Jimboy, Ambida, Toto, at Mac-mac.
  * Kwarto 3 - si Elvis, nakahiga, naka-cellphone, at nakalabas ang tiyan.
- Lumapit sa tao at pindutin ang KAUSAPIN button (o "E" sa PC) para kausapin.
- May tsismis din sila kung saan may nakatagong gamit.
- Usapan / ugali ng bawat tao: scripts/dialogue_data.gd
  (nandoon din ang kulay ng damit, buhok, at itsura nila, at kung saang
  kwarto sila nakalagay).
- Ang mismong low-poly na modelo ng tao: scripts/npc.gd

PAANO GAWING TOTOONG ITSURA NI GABRIEL
- Ilagay ang 3D model sa  assets/gabriel.glb  (kusa itong gagamitin), o
- Ilagay ang litrato ng mukha sa  assets/gabriel_face.png  (lalabas sa mukha ng character).
- Ang kulay ng damit/buhok/balat ay nasa taas ng scripts/player.gd.

FILES
- main.tscn / scripts/main.gd   : main menu, level select, save ng progress
- scripts/level.gd              : opisina, mga gamit, HUD, level complete
- scripts/player.gd             : si Gabriel
- scripts/npc.gd                : mga tao sa opisina na pwedeng kausapin
- scripts/dialogue_data.gd      : pangalan, kulay, at usapan ng mga tao
- scripts/touch_controls.gd     : joystick, camera look, arrow
- scripts/level_data.gd         : mga level
- scripts/multicab.gd           : multicab na may ladder sa bubong
- scripts/filipino_vehicles.gd   : tricycle, jeepney, bus, van at kotse para sa traffic
- scripts/fiber_mission.gd       : Fiber Install Mission (7 km drive, crossing, stop light, traffic, 14 subscriber)
- scripts/updater.gd             : in-app Check for Updates (download + install ng bagong APK)
