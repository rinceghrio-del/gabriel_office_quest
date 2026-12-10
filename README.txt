GABRIEL'S OFFICE QUEST  -  Godot 4 (3D, Android)
=================================================

PAANO BUKSAN SA PC
1. I-download ang Godot 4.3 (o mas bago, "Standard" version) sa godotengine.org  (~100 MB lang).
2. Buksan ang Godot > Import > piliin ang project.godot sa folder na ito.
3. Pindutin ang F5 para i-play.
   PC controls: WASD = lakad, arrow keys = ikot ng camera, E = kausapin.

PAANO I-EXPORT SA ANDROID (APK)
1. Mag-install ng JDK 17 at Android Studio (para sa Android SDK).
2. Godot: Editor > Manage Export Templates > Download and Install.
3. Godot: Editor > Editor Settings > Export > Android: ilagay ang
   Java SDK Path at Android SDK Path (at debug keystore kung hinihingi).
4. Project > Export > Add... > Android > i-click ang Export Project (.apk).
5. I-copy ang APK sa phone at i-install. (Naka-landscape na ang laro.)

PAANO PALITAN ANG LEVELS / GAMIT
- scripts/level_data.gd  -> pangalan ng level, laki ng kwarto, listahan ng gamit.
  Magdagdag lang ng bagong { ... } block para sa bagong level.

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
