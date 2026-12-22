Translate this addon
====================

1. Copy enUS.lua and name the copy after your language:

     deDE German      esES Spanish (Spain)           esMX Spanish (Latin America)
     frFR French      ruRU Russian                   koKR Korean
     itIT Italian     zhCN Chinese (simplified)      zhTW Chinese (traditional)
     ptBR Portuguese (Brazil)

2. In your copy, change the line near the top to your code and language name:

     WLGM.AddLocale("frFR", "Français", {

3. Translate the text on the RIGHT side. Never change the left side.

     ["Search"] = "Recherche",

4. Save the file as UTF-8 and restart the game (a /reload is not enough for a new file).

The addon uses the language of your game client. To choose another one, use the
box at the bottom right of the window, or type /wlgm lang frFR  (or: auto).

Good to know
- You do not have to translate everything. What is missing shows in English.
- Keep %s and %d, and keep \n (a new line). Do not use | in your text.
- Do not translate commands (.gm fly, $follow) or words in <...> behind them.
- Keep the names of buttons short (about 22 letters). The full name is always in
  the tooltip.
- Korean and Chinese letters need a game client in that language. Russian letters
  show on every client.
- An update of the addon can delete your file. Keep a copy, and send it to us:
  if we ship it, everybody gets it, with your name.
  https://github.com/WOWLegendsHQ/wow-legends-gm-addon/issues
  or our Discord, see https://wow-legends.eu
