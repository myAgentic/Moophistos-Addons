-- NPCs who stand still and trade, teach or have quests, on all four continents. Gifts lie next to such NPCs, so the one
-- beside a Gift helps to find it, see Nearby.lua.
--
-- FF.NPCS[map][cell], a cell being 256 by 256 yards: one line per NPC, 6 characters (x, y, height) and the name.
-- From AzerothCore's public database, GPL-2.0, https://github.com/azerothcore/azerothcore-wotlk

local _, FF = ...

FF.NPCS = {
  [0] = {
    [-58999] = [[
T5BqGYFleet Master Firallon
]],
    [-58001] = [[
+1CQGpPrincess Poobah
]],
    [-57999] = [[
qpePGSCowardly Crosby
]],
    [-56999] = [[
ZHVJGzGlyx Brewright
aVV8GzJaxin Chong
bvYdGvFlora Silverwind
chaAG0Gyll
enT7GpDrizzlik
e7VEGpQixdi Goodstitch
fDaiGfJutak
fJUSGpBlixrez Goodstitch
fRb+GkCatelyn the Blade
fxZcGfScooty
gHdKGfWhiskey Slim
hNe4GqDeeg
hld6GfInnkeeper Skindle
htYAGkGremnik Rizzlesprang
ihb4GfGrimestack
ipdSGfCrank Fizzlebub
irerGqKrazek
jFd7GfNixxrax Fillamug
jLa5GUOld Man Heming
jTftGmIan Strom
jhb5GfZandalarian Emissary
jjePGqKebok
jtajGfMyizz Luckycatch
j3fRGqGringer
kJYAGg"Sea Wolf" MacKinley
kZYDGUAuctioneer Kresky
kzc2GtFleet Master Seahorn
lBWOGUWigcik
mHQnGwXizk Goodstitch
mRcbGtBaron Revilgaz
mjQGGwGrarnik Goodstitch
mrTBGfSly Garrett
ntZXGgFin Fizracket
odTXGfCrazk Sparks
rxTaGnOglethorpe Obnoticus
tPVfGZFirst Mate Crazz
vBSXGnRikqiz
wZS3GaAuctioneer Graves
wnRiGnDizzy One-Eye
wpVQGYLandro Longshot
0ROWGoBrikk Keencraft
1BNsGoJansen Underwood
1PTlGXZarena Cromwind
1tPTGnMcGavan
33UGGXKizz Bluntstrike
45SQGXMazk Snipeshot
5hOhGoHurklor
6PN7GoFargon Mortalak
7BWLGYMarkel Smythe
+3T0GXHaren Kanmae
]],
    [-56998] = [[
pdB6GVViznik Goldgrubber
qhCHGVRickle Goldgrubber
rdALGVPrivateer Bloads
rzBgGYAuctioneer O'reely
]],
    [-56000] = [[
l5YGGlBloodsail Traitor
]],
    [-55999] = [[
ATVNGXNarkk
BNUaGXKelsey Yance
D7bTGZCaravaneer Ruzzgot
JJfEGZ"Shaky" Phillipe
MgDeGxSpirit Healer
1lbMGR"Pretty Boy" Duncan
]],
    [-55998] = [[
IlA+GZSprogger
I5ArGZCaptain Hecklebury Smotts
JdDdGZWharfmaster Lozgil
LvFkGZGrizzlowe
]],
    [-54002] = [[
rReYGYYenniku
]],
    [-54001] = [[
VZcSG9Witch Doctor Unbagwa
]],
    [-53000] = [[
+wTdGhSpirit Healer
]],
    [-51999] = [[
f5JlG4Short John Mithril
]],
    [-50005] = [[
hHeXHyKnaz Blunderflame
hXe+HyGnaz Blunderflame
]],
    [-50003] = [[
+aWcG3Spirit Healer
]],
    [-50001] = [[
tRSGGiSe'Jib
]],
    [-49000] = [[
Zra4GvNez'raz
bZacGSInnkeeper Thulbek
eFXYGRDurik
fjaCGvSquibby Overspeck
fpSDGTThysta
ghUxGTNargatt
gzVZGTFar Seer Mok'thardin
g7QwGUNerrist
hdZdGSHragran
kDdcGSZudd
kZU/GTCommander Aggro'gosh
kdYZGSBrawn
mxcdGSKragg
nlWmGTNemeth Hawkeye
uTbmGUMudduk
uhZ6GUUthok
ujTcGUVharr
ulRzGVKrakk
w9VEGTNimboya
xJULGTKin'weelay
0JUZGTAngrun
]],
    [-48004] = [[
/pChHCGalvan the Ancient
]],
    [-47013] = [[
1rRgFxWarlord Dar'toon
2NQjFxWatch Commander Relthorn Netherwane
]],
    [-47012] = [[
4AN0GYSpirit Healer
]],
    [-46999] = [[
H6WPGTSpirit Healer
]],
    [-46996] = [[
sZbQGmAl'tabim the All-Seeing
tdblGVMaywiki of Zuldazar
tpdYGXRin'wosho the Trader
y7b2GSExzhal
27dnGWMolthor
+VbgGTJin'rokh the Breaker
]],
    [-46995] = [[
vbB8GRVinchaxa
]],
    [-46010] = [[
WZV4GQDaio the Decrepit
]],
    [-46001] = [[
k3ZLGbHemet Nesingwary Jr.
mfYbGbJaquilina Dramet
m5ZgGbAjeck Rouack
npZ/GbSir S. J. Erlgadin
n1ZJGbBarnil Stonepot
4gDgGsSpirit Healer
]],
    [-45995] = [[
F7FQGVFalthir the Sightless
]],
    [-45012] = [[
nTLJGRKum'isha the Collector
]],
    [-45001] = [[
s5EmHbNizzle
x9H1HcBrother Nimetz
zxJLHbCorporal Sethman
0ZGXHbSergeant Yohwa
0vIkHcCorporal Kaleb
3xGKHcLieutenant Doren
4DG1HcCorporal Bluth
]],
    [-44995] = [[
92V4HqGrimbooze Thunderbrew
]],
    [-44994] = [[
D7alGSKriggon Talsone
]],
    [-44993] = [[
cPVxGbCaptain Grayson
]],
    [-44014] = [[
mdSXHfAlexandra Constantine
27OOHRQuartermaster Lungertz
7JaVHREnohar Thunderbrew
]],
    [-44012] = [[
tNbJGbDeathly Usher
]],
    [-44008] = [[
jLFJG/Apprentice Darius
j9EFG/Archmage Alturus
k5EMG/Archmage Leryda
oQa2HYSpirit Healer
]],
    [-43998] = [[
5NNaGzAgent Kearnen
]],
    [-43994] = [[
LKVLG3Spirit Healer
]],
    [-43017] = [[
nZZ/GmKatar
]],
    [-43016] = [[
lRA/GmTok'Kar
]],
    [-43014] = [[
BpMqH3Thadius Grimshade
CpJ2H3Ambassador Ardalan
DVJgH3Watcher Mahar Ba
IhMxH3Nina Lightbrew
OjQEHTStrumner Flintheel
PXa1HTBernie Heisten
]],
    [-43012] = [[
ehQuGdBloodmage Lynnore
fBRHGdBloodmage Drazial
rAO4GeSpirit Healer
]],
    [-43006] = [[
49TdG4Blind Mary
]],
    [-43005] = [[
5QKwGzSpirit Healer
]],
    [-43002] = [[
VNP4G3Watcher Dodds
qeDYG7Spirit Healer
]],
    [-42995] = [[
Mla4HDDefias Profiteer
]],
    [-42014] = [[
sQZ4GmSpirit Healer
9Rf+GlHaromm
]],
    [-42013] = [[
+hJaGlMalosh
/fJMGlBengor
]],
    [-42012] = [[
d7H1GtFallen Hero of the Horde
2FddGmWatcher Biggs
]],
    [-42010] = [[
IpC8GsItharius
]],
    [-42006] = [[
qva1HCViktori Prism'Antras
7Jb8G4Malissa
7XdqG5Whit Wantmal
]],
    [-42005] = [[
hrPwGrGavin Gnarltree
jfOLGrMatt Johnson
mPJ9GsJonathan Carevin
nJDAG1Finbus Geargrind
nrIPGtScott Carevin
ntDSG1Cog Glitzspinner
nvJ7GsElaine Carevin
oNLDGxBenjamin Carevin
oZOZGuClarise Gnarltree
pXA8G1Herble Baubbletump
rxVdGuCouncilman Millstipe
slTAGtSirra Von'Indi
t9UrGuAmbassador Berrybuck
vzPyGsCommander Althea Ebonlocke
wBTYGuClerk Daltry
x9VZGwLord Ello Ebonlocke
yLVyGwAnchorite Delan
zJIcGrWatchmaster Sorigal
zXOXGsSteven Black
1xIwGxSheri Zipstitch
11IGGxDanielle Zipstitch
2nMfGsWatcher Brownell
3BISGsMadame Eva
3JGuGtAlyssa Eva
35PFGzGunder Thornbush
6VInGsLohgan Eva
6pPKGsTavernkeep Smitts
7BO2GsInnkeeper Trelayne
7jCpG6Felicia Maline
8rPjGsBarkeep Hann
]],
    [-41999] = [[
OPLSG9Bliztik
lYEsGwSpirit Healer
]],
    [-41997] = [[
Wtc6GxGina MacGregor
XZcmGxWilliam MacGregor
YrcbGxMike Miller
+3fsHNQuartermaster Lewis
]],
    [-41996] = [[
YpR0GzInnkeeper Heather
cbReGyKirk Maxwell
c7M6GyScout Galiaan
d3UmGzChristopher Hewen
e7BqGyThor
wQW2GvSpirit Healer
8NCOHNCaptain Danuvin
8zCpHNGryan Stoutmantle
85FgHHThe Defias Traitor
9zBKHwScout Riell
]],
    [-41017] = [[
r8csGnSpirit Healer
]],
    [-41014] = [[
FTfAGqRogvar
GHepGqKartosh
Hhe2GqGreshka
]],
    [-41013] = [[
AFJ+GlDar
BZH/GsRartar
CLIpGlInnkeeper Karakul
CTJwGsBanalash
GhA1GlLorrin Foxfire
HxBQG4Helgrum the Swift
H9HgGkHekkru
IvBCGlCersei Dusksinger
IxBHG4Dispatch Commander Ruag
JNGBGmBreyk
JZAtG4Fel'zerul
LREvGkThultash
OjCnGkOgromm
QnCXGmGrokor
Q3G4GlThultazor
SZLKGkInfiltrator Marksen
WRHyGmGharash
WRI7GmThralosh
YJHMGmHartash
aBI4GmGrimnal
]],
    [-41011] = [[
medDGpSpirit Healer
]],
    [-41007] = [[
ihfzHsDeathstalker Zraedus
]],
    [-41006] = [[
kPBAHtApothecary Faustin
]],
    [-41000] = [[
1RJTG3Abercrombie
]],
    [-40998] = [[
phN5GrSven Yorgen
tdOIGrLars
]],
    [-40012] = [[
e3f9GmHolaaru
ifeRGmMasat T'andr
ixfoGmMagtoor
]],
    [-40011] = [[
hRATGmAnchorite Avuun
]],
    [-40006] = [[
p5UBGuKzixx
qPTrGuWatcher Callahan
]],
    [-40000] = [[
4hEsGzMaybell Maclure
57IJGzJoshua Maclure
]],
    [-39996] = [[
b1D5G0Farmer Saldean
f/CQG2Salma Saldean
]],
    [-39015] = [[
VXOaGmGalen Goodward
]],
    [-39006] = [[
xyRUHPStormwind Guard
2OU4HLStormwind Guard
5OT2HLStormwind Guard
]],
    [-39000] = [[
PFEzGxBilly Maclure
QXE6GxGerard Tiller
]],
    [-38999] = [[
NfedGxTommy Joe Stonefield
WRJjG1Ma Stonefield
XlKTG1"Auntie" Bernice Stonefield
Z1IUG2Gramma Stonefield
fZNvG0Homer Stonefield
]],
    [-38998] = [[
qOWQGwStormwind Guard
tIZeGxStormwind Guard
74F1G0Stormwind Guard
]],
    [-38997] = [[
gvS8GuVerna Furlbrow
hFSyGvFarmer Furlbrow
xGFOGqStormwind Guard
]],
    [-38994] = [[
CIbtG1Spirit Healer
]],
    [-38014] = [[
eLKlIKWilma Ranthal
fLMKIKBernard Brubaker
fvKGIKClyde Ranthal
]],
    [-38013] = [[
AdRlHLCaptured Servant of Azora
]],
    [-38012] = [[
/OH5IXSpirit Healer
]],
    [-38008] = [[
dlSMHMGuard Parker
]],
    [-38006] = [[
rcVGHDSpirit Healer
trQ3HGMarshal Haggard
9PWeG/Drake Lindgren
]],
    [-38005] = [[
Y7M+G4Antonio Perelli
aoeJG4Stormwind Guard
bWaXG4Stormwind Guard
dde/G5Guard Thomas
vtIPHAEldrin
xDHMHASara Timberlain
]],
    [-38003] = [[
l7GPHzKitta Firewind
pUUjHKSpirit Healer
rvE+HzTheocritus
s5HQHrMorley Eberlein
utGcHzDawn Brightstar
]],
    [-38001] = [[
/pe7HCRemen Marcot
/zfVHCMaximillian Crowe
]],
    [-38000] = [[
57JGHJRemy "Two Times"
6dKfHJTharynn Bouden
9qJTHJStormwind Guard
]],
    [-37998] = [[
QVWyG1Deputy Rainer
ShSdG3Quartermaster Hudson
S7R1G3Quartermaster Hicks
TlSrG3Veldan Lightfoot
XjXbG3Sergeant De Vries
ZQWVHFStormwind Guard
]],
    [-37009] = [[
HFIQHXDeputy Feldon
JNIoHVAriena Stormfeather
O1GEHUGuard Howe
eHMFHOShawn
eHMTHOHilary
i3PfHOArantir
j5PfHQLucius
nJSaHQMatthew Hooper
u/AuHUMarshal Marris
wNEbHUForeman Oslow
zHRCHPVernon Hale
0vQaHQDockmaster Baren
0zKgHQKaren Taylor
09NlHQLindsay Ashlock
09MnHQAmy Davenport
1JHmHQVerner Osgood
3pUZHQGuard Berton
3vS6HQPenny
4FIsHQKara Adams
4JH2HQDorin Songblade
7ZSKHQKimberly Hiett
7ZR5HXFranklin Hamar
8HTzHXWiley the Black
+BSXHQInnkeeper Brianna
+XThHQYorus Barleybrew
/XKRHUMagistrate Solomon
/fTbHQDarcy
]],
    [-37008] = [[
TgDQHKSpirit Healer
4jAVHdMartie Jainrose
43CeHdLamar Veisilli
6jAyHeAlma Jainrose
]],
    [-37006] = [[
Aje2G5Supervisor Raelen
ArWmG/Rallic Finn
ELS1G/Katie Hunter
HvSGG/Randal Hunter
H4TjG/Pinto
QzYDHCTerry Palin
]],
    [-37001] = [[
BRfbHJTomas
WfRXHLLee Brown
W9XTHRHelene Peltskinner
XRSAHLJason Mathers
YFWsHRAdele Fielder
]],
    [-37000] = [[
ABDbHIMelika Isenstrider
AFETHQZaldimar Wefhellt
A9NnHKBrother Wilhelm
BZAAHJToddrick
BhGBHJErma
BjBlHQKeryn Sylvius
BnJQHJMarshal Dughan
BrBNHJBrog Hamfist
BzLvHLCorina Steele
CVCBHJInnkeeper Farley
CbK+HKAndrew Krighton
CjNqHKLyria Du Lac
C1EJHQPriestess Josetta
C7D/HJWilliam Pestle
DBBDHJBarkeep Dobbins
DlMdHKKurran Steele
DzDqHQMichelle Belle
D1K+HKSmith Argus
EcJIHJStormwind Guard
gwUoHOSpirit Healer
]],
    [-36010] = [[
GSfZHqSpirit Healer
]],
    [-36009] = [[
ABLAHTBailiff Conacher
ADdqHjGretchen Vogel
BJTyHQBarkeep Daniels
BTTKHQBartender Wental
BleGHeChef Breanna
CxTTHQGloria Femmel
C5d0HeCrystal Boughman
DvTGHQSherman Femmel
Kra9HpHenry Chapal
LXXhHpGerald Crawley
]],
    [-36004] = [[
VnE9HcHenze Faulk
]],
    [-36001] = [[
q3aQHoFalkhaan Isenstrider
]],
    [-36000] = [[
J5AFHgDonni Anthania
nBSkIDHerbalist Pomeroy
oBTFIDAlchemist Mallory
]],
    [-35999] = [[
eGUwHsStormwind City Guard
gmTEHsStormwind City Guard
iYXEHtStormwind City Guard
mcUgHtStormwind City Guard
rdWRHtSquire Rowe
6jRqHcJorgen
]],
    [-35998] = [[
uFEuHZFarseer Umbrua
3veeHyLilyssia Nightbreeze
5Be5HyTel'Athir
5Fd+HyMaria Lumere
5bFfHuMajor Mattingly
6DeOHyEldraeith
]],
    [-35997] = [[
cbIWH5Connor Rivers
ghHoH9Joachim Brenlow
hBG/H9Steven Lohan
h/G4H9Angus Stern
zBMcGuMaginor Dumas
zRNlIlHigh Sorcerer Andromath
zxJzH6Archmage Malin
0ROpGuElsharin
2JENH5Collin Mauren
3RWiIFCharys Yserian
4RJrGuLarimaine Purdue
4hL3GuJennea Cannon
8BfuH1Jalane Ayrole
9hBdHwTannysa
+xFAH+Evan Larson
/RG0H9Wynne Larson
/hFNH+Thurman Schneider
]],
    [-35996] = [[
4xBPH1Sandahl
6BACH2Zggi
6BALH2Zardeth of the Black Claw
6RCMH1Gakin the Darkbinder
7BCIH1Demisette Cloyce
8RBfH1Spackle Thornberry
9RAvH1Ursula Deline
]],
    [-35009] = [[
yzOnIcCorporal Keeshan
]],
    [-35001] = [[
DFPdHkDeputy Willem
IVHjHhDrusilla La Salle
JAIYHhSpirit Healer
KbF8HiLlane Beshere
LXFHHiBrother Sammuel
MpS+HiJanos Hammerknuckle
M7SbHiMerissa Stilwell
OXLrHiMarshal McBride
OdJSIBBrother Neals
OnR6HiBrother Danil
PdRBHiGodric Rothgar
PlRlHiDermot Johns
VTItHiBrother Paxton
WtLmHhEagan Peltskinner
YJFoHhJorik Kerridan
anH1HiPriestess Anetta
bHIeHpKhelden Bremen
bbD/HiMilly Osworth
]],
    [-34999] = [[
IDcKHuField Marshal Afrasiabi
fDdQH+Dungar Longdrink
jBNUH+Renzik "The Shiv"
j3MlH1Sloan McCoy
kLNSH+Master Mathias Shaw
mHJBH2Jasper Fel
mnJfHvDoc Mixilpixil
qdJAH3Lord Tony Romano
stUfH5Captain Dirgehammer
txTwH4Lieutenant Rachel Vaccar
uDU/H5Knight-Lieutenant T'Maire Sydes
uHTiH4Lieutenant Jackspring
ujVOH5Lieutenant Tristia
uvTMH4Sergeant Major Clate
vxUfH4Captain O'Neal
wRUHH4Master Sergeant Biggins
wUTAH+Alliance Brigadier General
znSHH1Lieutenant Karter
z7PMH1Osborne the Night Man
6nbrHzSimon Tanner
7BarHzRandal Worth
7Tb6HzJillian Tanner
7ta4HzLittle Noah
85arHzMaris Granger
85bqHzAlyssa Griffith
9jbSHzSeoman Griffith
/jPBH4Wilhelm Strang
/pJMIAAnder Germaine
]],
    [-34998] = [[
BhBIHxGeneral Marcus Jonathan
CaDKHwStormwind City Guard
FLNkH0John Burnside
FcAxHwStormwind City Guard
GLMpH0Newton Burnside
HNLuH0Olivia Burnside
QDVNH0Julia Gallina
QEH6HtStormwind City Guard
QnMZHvRebecca Laughlin
RkQCH0Stormwind City Guard
SdU/H0Roberto Pupellyverbos
StMzHvAldwin Laughlin
SxUcH0Suzetta Gallina
XDUNHyInnkeeper Allison
XvO+HwKeldric Boucher
YDOTHwKyra Boucher
ZlOLHwMorgan Pestle
acDqH6Stormwind City Guard
afH9H1Elling Trias
b7M3HvRenato Gallina
cLHPHvBen Trias
clGzHvElaine Trias
e0aXHyStormwind City Guard
f7MtHuStephanie Turner
gFKiHwThurman Mullby
hBAbHzLittle Adeline
hBA+HzBernard Gump
hWMzHuStormwind City Guard
h7TNHxAuctioneer Chilton
ifAwHzFelicia Gump
inSfHxAuctioneer Fitch
itKxHwEdna Mullby
kXSiHxAuctioneer Jaxon
kpRxHwMaster Sergeant Maclure
mPPyHuIan Drake
nBftHwCatherine Leland
nXf7HwArnold Leland
o/MoHxWoo Ping
pJYoH2Frederick Stover
qDX1H2Lina Stover
qZL6HxGunther Weller
rFMNHxMarda Weller
sRQBHxHarlan Bagley
svQqHxCarla Granger
tnZLH0Rema Schneider
tpQxHxLara Moore
ufQ6HxAldric Moore
ulYvH0Lisbeth Schneider
13SOH5Jelinek Sharpshear
]],
    [-34997] = [[
AhF8H9Sellandus
BhcNIKJarel Moor
CRQXH8Owen Vaughn
DdD2HrDuncan Cullen
ETD8HrAlexandra Bolero
EfCOHxClavicus Knavingham
FHDNHrLawrence Schneider
FfEFHrGeorgio Bolero
SRbMINDarian Singh
XhGyHyAdair Gilroy
YBLsH0Stanly McCormick
YJEOHyAllan Hafgan
YREpHyArdwyn Cailen
YZLJH0Catarina Stanford
ZbEdHxLucan Cordell
ZwVPH2Stormwind City Guard
aBErHxJessara Cordell
aBG2HyMazen Mac'Nadir
bRHxH5Acolyte Dellis
bjELHwBetty Quin
fha7HyCaretaker Folsom
jwFSHzStormwind City Guard
nQLwHzStormwind City Guard
oHHjHyWarden Thelwater
3ha5HySylista
]],
    [-34996] = [[
tRIqHtArgos Nightwhisper
uBJgHtSheldras Moontree
0RMkHtMaldryn
2hI7HuTheridran
6BJ3HtNara Meideros
7xS8HyShylamiir
]],
    [-33999] = [[
AbPwH4Osric Strang
DrIZH+Wu Shen
D3IuH+Ilsa Corbin
FtWGHzDashel Stonefist
HzV3H1Miles Sidney
IjbqH1Mayda Thane
KrYzH4Gerik Koen
K7PpH4Heinrich Stone
W1P2H3Harry Burlguard
XRNlH0Stephen Ryback
X7MzH0Erika Tate
YdPHH+Kendor Kabonka
YhP/H3Reese Langston
Y5QoH3Bartleby
jTONH9Lord Baurles K. Wishock
mhQQH8Count Remington Ridgewell
xRJCIJBishop DeLavey
6xeqH0Wilder Thistlenettle
]],
    [-33998] = [[
EMIUHxStormwind City Guard
GIPfHxStormwind City Guard
KHBGH1Bryan Cross
UNf1HxBrother Kristoff
UtdDHxOrphan Matron Nightingale
l1bLH9Royal Factor Bathrilor
mdZ9H2Baros Alexston
r0WIHyStormwind City Guard
8BAhH1Brohann Caskbelly
]],
    [-33997] = [[
JRDzH2Theresa Moulaine
KXDJH2Agustus Moulaine
PGFHHxStormwind City Guard
PQXjH0Stormwind Harbor Guard
RXS3HzLil Timmy
RxO1H3Gregory Ardus
UaUXH0Stormwind Harbor Guard
eoctHwStormwind Harbor Guard
fxONH7Lord Grayson Shadowbreaker
ghLnH7Arthur the Faithful
iAakHxStormwind Harbor Guard
ixOBH7Katherine the Pure
lBIeH7Brother Sarno
nhJuH7Duthorian Rall
rxK6H7Bishop Farthing
tRKGH7Archbishop Benedictus
uRDuH7Brother Cassius
uRL7H+Brother Joshua
vBL1H+Gazin Tenorm
vxEOH7Shaina Fuller
wBLyH+High Priestess Laurena
zhFKHxBrother Crowley
2sadHZStormwind City Guard
]],
    [-33996] = [[
V2bFGVStormwind Harbor Guard
YSa7GVAuberdine Sentinel
b0b0GVAuberdine Sentinel
cIcxGVStormwind Harbor Guard
cWM2GjStormwind Harbor Guard
e+VfGVStormwind Harbor Guard
hcLhGiStormwind Harbor Guard
zOIRGiStormwind City Guard
2KcOGVStormwind Harbor Guard
2wVcGWStormwind Harbor Guard
8qcOGVStormwind Harbor Guard
]],
    [-33995] = [[
OEC7GVStormwind Harbor Guard
OqEUGVAuberdine Sentinel
PtGYGVNayura
RuFXGVAuberdine Sentinel
T4EfGVStormwind Harbor Guard
2QIvGVStormwind Harbor Guard
2cBvGVStormwind Harbor Guard
8sBtGVStormwind Harbor Guard
8sIoGVStormwind Harbor Guard
]],
    [-33011] = [[
MRF7JTJalinda Sprig
Q3IAJLMayara Brightwing
RXIYJLMarshal Maxwell
RtEcJSHelendis Riverhorn
TBJEJKOralius
UbGrJMFelder Stover
UvJ4JKBorgus Stoutarm
XZKPJJGabrielle Chase
]],
    [-32999] = [[
BKJeILLady Jaina Proudmoore
BRIrIKEmissary Taluun
BpJoILKing Varian Wrynn
CHJzILAnduin Wrynn
GxSnIJMajor Samuelson
GxDQIJBehsten
JxYWIMTyrion
LhBDIJBeka Zipwhistle
ODEdIJAlison Devay
PkCEIJAlliance Brigadier General
P5DSIJDevin Fardale
QPCeIJArcanist Paharin
ZRURIKDonyal Tovald
ZhP/IKMilton Sheaf
]],
    [-32998] = [[
DhWmH3Gelman Stonehand
DxFVHvJenova Stoneshield
EROAHvKaita Deepforge
EhW5HwBrooke Stonebraid
FRLAHvFuren Longbeard
FtOcHwBenik Boltshear
FxMGHvDane Lindgren
GBNHHwTherum Deepforge
GhFJHwKarrina Mekenda
HhQwHyThulman Flintcrag
HxOhHwHank the Hammer
IRFJHwEinris Brightspear
IxDrH3Thorfin Stoneshield
JhEkHwUlfir Ironbeard
NRWGHvBorgus Steelhand
ORPWHvShoni the Shilent
PBWkHvKathrum Axehand
PRVpHvGrimand Elmore
YhQ8HwSprite Jumpsprocket
ZRQhHwLilliam Sparkspindle
ahP2HvBillibub Cogspinner
]],
    [-32996] = [[
FwVcGWStormwind Harbor Guard
KULJGiStormwind Harbor Guard
NOcMGVStormwind Harbor Guard
NWF5GwStormwind City Guard
PyLEGiStormwind Harbor Guard
TocJGVStormwind Harbor Guard
UmVZGWStormwind Harbor Guard
ZvKLHJThargold Ironwing
ccKzHJStormwind City Guard
jmVgGWStormwind Harbor Guard
kIcOGVStormwind Harbor Guard
qkcRGVStormwind Harbor Guard
1wJKGiStormwind Harbor Guard
7SVcGWStormwind Harbor Guard
]],
    [-32995] = [[
HLE2GbGalley Chief Paul Kubit
HhCDGlCaptain Paul Carver
TmHuGVStormwind Harbor Guard
ToBhGVStormwind Harbor Guard
kGOIGVStormwind Harbor Guard
kSAqGVStormwind Harbor Guard
kVPPGVLeesha Tannerby
kWIKGVStormwind Harbor Guard
qgAtGVStormwind Harbor Guard
qkOFGVStormwind Harbor Guard
qmIMGVStormwind Harbor Guard
]],
    [-32010] = [[
zKX6IMSpirit Healer
]],
    [-31995] = [[
cALKGYStormwind Harbor Guard
jfRTGSSteven Allen
]],
    [-31006] = [[
EOWyIWSpirit Healer
7HLdIcGrark Lorkrub
]],
    [-30012] = [[
ILCgITCyrus Therepentous
]],
    [-30009] = [[
r/OJI1Vahgruk
swT4IiSpirit Healer
tDPzI2Tinkee Steamboil
tfOEI2Gruna
thQGI2Maxwort Uberglint
uPQoI2Ragged John
vFQsI1Mathredis Firestar
3DMyI1Yuka Screwspigot
3PNbI1Kibler
]],
    [-30005] = [[
VBUoKNFranclorn Forgewright
kTIbKtBodley
q1eBJFLothos Riftwaker
]],
    [-30003] = [[
HxQNJZMor'zul Bloodbringer
HzRIJZGorzeeki Wildeyes
]],
    [-29007] = [[
wfGXKFSarah Tanner
]],
    [-29005] = [[
zrFvKPRaze
0PD4KPGraw Cornerstone
0TFUKPNilith Lokrav
]],
    [-28014] = [[
A5cUKFTheldurin the Lost
PiL7KCSpirit Healer
]],
    [-28007] = [[
oNFWJ6Dorius Stonetender
]],
    [-28006] = [[
+YflIvSlave Worker
/gf0JGSlave Worker
]],
    [-27015] = [[
RnZJKNThorkaf Dragoneye
epbhKEGarek
]],
    [-27013] = [[
kLYTKBRigglefuzz
lJY1KBMartek the Exiled
l9YDKBJazzrik
]],
    [-27009] = [[
aQB4KpSpirit Healer
3dRxKEThunderheart
4VJcKVAdvisor Sarophas
5bStKEHierophant Theodora Mulvadania
5nTFKEShadowmage Vivian Lagrave
5vJkKnGalamav the Marksman
6JJ0KnLexlort
6VQuKEGreth
6lKCKnWarlord Goretooth
7tTEKESranda
7/H9KnNeeka Bloodscar
]],
    [-27007] = [[
MGf3KCSpirit Healer
]],
    [-27006] = [[
AcazI4Slave Worker
BgcPJESlave Worker
C4fXJoSlave Worker
D0YSI/Slave Worker
nMVUJUSlave Worker
peS1JSSlave Worker
]],
    [-27005] = [[
CiHbJDSlave Worker
FIM0JVSlave Worker
GUC3JqSlave Worker
GmQHJTSlave Worker
HaD+JDSlave Worker
HuFIJpSlave Worker
ImGAJBSlave Worker
LiKCJFSlave Worker
keRrJKSlave Worker
lCUoJKSlave Worker
nYKYJISlave Worker
oWB8JISlave Worker
okXvJKSlave Worker
t2YFJKSlave Worker
wGDpJHSlave Worker
w+H3JGSlave Worker
ykM6JKSlave Worker
0IUJJKSlave Worker
3uLNJGSlave Worker
42H6JHSlave Worker
5UGTJGSlave Worker
5oRJJKSlave Worker
5/KZKASquire Maltrake
6BKtKAKalaran Windblade
+CFaJESlave Worker
/qQAJJSlave Worker
]],
    [-26014] = [[
LtV/KnProspector Ryedol
MFU0KnSigrun Ironhew
]],
    [-26011] = [[
FlLbKDLotwil Veriatus
INL0KFLucien Tosselwrench
]],
    [-26009] = [[
ArUlKMJarkal Mossmeld
BLSYKFGrawl
BfTXKFInnkeeper Shul'kar
CjTCKFGorn
F9PsKEGorrik
]],
    [-26006] = [[
fMd4JZSlave Worker
hwf5JFSlave Worker
n4dlJFSlave Worker
0Qa7JFSlave Worker
6CdaJFSlave Worker
]],
    [-26005] = [[
AqNqJKSlave Worker
CGFsJESlave Worker
ECHLJESlave Worker
FQNnJJSlave Worker
HIHZJGSlave Worker
NkDqJMSlave Worker
QYQxJKSlave Worker
UKEBJNSlave Worker
VaROJKSlave Worker
YLWeLGGrisha
YPN0LGLanie Reed
ZYDeJGSlave Worker
bCPcJKSlave Worker
g/LaLFMaster Smith Burninate
jgIUJFSlave Worker
jnMBLFHansel Heavyhands
j1MrLFEvonice Sootsmoker
ktK7LFTaskmaster Scrange
mtNVLWOverseer Oilfist
oPOYLFLookout Captain Lolo Longstriker
qaI5JESlave Worker
r9E4JEDying Archaeologist
tuKhJHSlave Worker
zCK/JFSlave Worker
2QUoLISpirit Healer
58IvJFSlave Worker
9eFhJFSlave Worker
+aCuJFSlave Worker
]],
    [-26004] = [[
ouFbLfHighlord Mastrogonde
pPFKLgZamael Lunthistle
]],
    [-25014] = [[
dWL8KMSpirit Healer
]],
    [-25000] = [[
lzQ4NAHands Springsprocket
pDTHM8Mountaineer Thalos
]],
    [-24999] = [[
o1JYMPSten Stoutarm
qZIDMPYori Crackhelm
rtICMPAdlin Pridedrift
t3KYMPBalir Frosthammer
8AIsMgSpirit Healer
]],
    [-24998] = [[
HNHeMSNori Pridedrift
JRG4MSGrelin Whitebeard
sZWHMRTalin Keeneye
]],
    [-24996] = [[
FfejGXHigh Admiral "Shelly" Jorrik
]],
    [-24012] = [[
TpGPJ2Hammertoe Grez
]],
    [-24011] = [[
+vVoLHMountaineer Gravelgaw
]],
    [-24010] = [[
bxIFLGMountaineer Pebblebitty
]],
    [-24002] = [[
gCWcM8Ironforge Mountaineer
]],
    [-24001] = [[
gHGzMnHegnar Rumbleshot
6uXhMUIronforge Mountaineer
]],
    [-23999] = [[
F1PwMcBromos Grummner
J5QAMcGrundel Harkin
KvQ0McRybrad Coldbank
LfRgMcFelix Whindlebolt
MlSnMcSolm Hargrin
NDNpMcThorgas Grimson
OzPxMcThran Khorman
V1RMMZBranstock Khalder
V5QJMZDurnan Furcutter
V/QhMZMarryk Nurribit
XpP8MfWren Darkspring
XzQ4MfAlamar Grimm
]],
    [-23017] = [[
xFG/MoDaryl the Youngling
0/MTMnKelt Thomasin
3JM+MnVyrin Swiftwind
3TJzMoKat Sampson
6dIFMoIrene Sureshot
6xKaMoXandar Goodbeard
8lIhMoCliff Hadin
9JLRMoClaude Erksine
/LKtMoDargh Trueaim
]],
    [-23015] = [[
rlHBLTMagmar Fellhew
uXHRLTAldren Cordon
wVDcLSProspector Ironband
]],
    [-23014] = [[
ezSwLCMiran
fTS1LCHuldar
qTIHK/Thragomm
]],
    [-23011] = [[
HdV2LFMountaineer Wallbang
IVVKLFThorvald Deepforge
LTWrLTCaptain Rugelfuss
N1arLKMountaineer Cobbleflint
]],
    [-23009] = [[
Z7fGMoNarm Faulk
]],
    [-23007] = [[
oXX9MSForeman Stonebrow
rVagMPSenator Mehr Stonehallow
rbZTMPFrast Dokner
vhWeMPDank Drizzlecut
2Na2MPKazan Mogosh
2dYtMPProspector Gehn
3dcUMPCook Ghilm
]],
    [-23003] = [[
eacpMxIronforge Mountaineer
2geAMeSpirit Healer
9Vd2MkTog Rustsprocket
+Bd5MkGimrizz Shadowcog
]],
    [-23002] = [[
7gB2MdPeria Lamenur
87BmMdSenir Whitebeard
]],
    [-22017] = [[
CjM4MoMarek Ironheart
]],
    [-22012] = [[
zzRxLsThorgrum Borrelson
5bM/LRHonni Goldenoat
7DG+LYGhak Healtouch
7fOsLSVidra Hearthstove
8FMILWDrac Roughcut
+hO8LSYanni Stoutheart
+5JBLbKali Healtouch
/hMQLTInnkeeper Hearthstove
]],
    [-22010] = [[
mFOHMhMountaineer Barleybrew
]],
    [-22008] = [[
ieOkMeIronforge Mountaineer
n+ZyMhSpirit Healer
]],
    [-22006] = [[
VHcsMeYarlyn Amberstill
XvaiMfVeron Amberstill
dReCMmTuruk Amberstill
djc6MlRudra Amberstill
]],
    [-22005] = [[
HUcgMgIronforge Mountaineer
]],
    [-22003] = [[
Gff3MiShelby Stoneflint
Ghb8MZJarven Thunderbrew
GldsMgGranis Swiftaxe
G5e0MgThamner Pol
G5cdMfHogral Bakkan
HndmMgInnkeeper Belm
IlexMgKreg Bilmn
JZbxMfGremlock Pilsnor
KTelMgTannok Frosthammer
KXdyMgMaxan Anvol
LRc2MkMagis Sparkmantle
LTcOMkAzar Stronghammer
ZNMXMZBronk Guzzlegear
ZzNaMZYarr Hammerstone
hFM7MbLoslor Rudge
jMMmMaIronforge Mountaineer
jxKtMaBeldin Steelgrill
ntPxMZPilot Stonegear
pXQ+MaPilot Bellowfiz
p1MaMaCaptain Tread Sparknozzle
qjRoMaToby Zeigear
rtSsMaBinjy Featherwhistle
tHS1MbMilli Featherwhistle
uHMlMb'Thunderflash'
u7M2MaPilot Muzzlesprock
yXQUMaGnomeregan Medic
4GQBMZIronforge Mountaineer
]],
    [-22002] = [[
DXHPMoGrif Wildheart
FUCvMeIronforge Mountaineer
I9A+MhRagnar Thunderbrew
KECxMeIronforge Mountaineer
KVKcMdGrawn Thromwyn
K6F+MiIronforge Mountaineer
MZKIMdTognus Flintfire
MfLHMdGamili Frosthide
N9LPMdBoran Ironclink
OjF8MiTharek Blackstone
PxKXMdThrawn Boltar
QoFIMgIronforge Mountaineer
UQGOMoIronforge Mountaineer
hbGxMcOzzie Togglevolt
hhHBMbRazzle Sprysprocket
tqAYMdIronforge Mountaineer
]],
    [-22000] = [[
OvMaN0Tundra MacGrann
9UEnMcSpirit Healer
]],
    [-21999] = [[
9HFyMaKeeg Gibn
/ZHaMaRejold Barleybrew
]],
    [-21015] = [[
BxLoLBBingles Blastenheimer
McHmLGSpirit Healer
]],
    [-21013] = [[
nna1K9Warg Deepwater
pfb6K/Khara Deepwater
]],
    [-21012] = [[
A9PWLULina Hearthstove
CRHJLQBrock Stoneseeker
ENGZLQJern Hornhelm
FRGxLPKarm Ironquill
GAWgLmSpirit Healer
IFReLUMorhan Coppertongue
LJK2LVRann Flamespinner
PnK0LSBailor Stonehand
RpPfLeMagistrate Bluntnose
WRLQLmVrok Blunderblast
]],
    [-21010] = [[
1FczMhPilot Hammerfoot
]],
    [-21007] = [[
fMSOOCIronforge Mountaineer
mwTNOCIronforge Mountaineer
oaUEOCIronforge Guard
pOUxOCIronforge Mountaineer
+mL8OCPeria Lamenur
]],
    [-21005] = [[
GXd4MbFather Gavin
]],
    [-21004] = [[
0wSgOLSpirit Healer
]],
    [-21003] = [[
Amb5MgIronforge Mountaineer
bAf1MVIronforge Mountaineer
eYWjMrIronforge Guard
tcD3NPIronforge Guard
w+E6NQIronforge Guard
zcBqNfIronforge Guard
]],
    [-21000] = [[
INfHMUGretta Ganter
slG2MSPaxton Ganter
]],
    [-20999] = [[
A/HbMaMarleth Barleybrew
DFH4MaBurdrak Harglhelm
]],
    [-20998] = [[
J1GWMcOnin MacHammar
]],
    [-20007] = [[
tyF8OHIronforge Guard
1cHmOHIronforge Mountaineer
+QUSOHIronforge Mountaineer
]],
    [-20006] = [[
Nte7OGPilot Longbeard
kNfIOGBruuk Barleybeard
kVfnOGTisa Martine
lvfZOOEdris Barleybeard
xtf4OQSkolmin Goldfury
zpfcOJBretta Goldfury
]],
    [-20005] = [[
M9AxOGXiggs Fuselighter
ReBOOOAlliance Brigadier General
SHBSOOKelv Sternhammer
SjBtOOArcanist Laniria
SnA3OOMuren Stormpike
SzEnOMKelstrum Stonebreaker
S9AVOOMax Xim
TPAqOODaera Brightspear
TXBwOOLixa Felflinger
TfJTONBixi Wobblebonk
TnKWONBuliwyf Stonehand
TvJ+OGThalgus Thunderfist
UVBPOOBorim Goldhammer
UrI/ONKelomir Ironhand
UtJKOGBrenwyn Wintersteel
VFFqOMBilban Tosslespanner
VZJVOGHegnar Swiftaxe
VpQvOJLissyphus Finespindle
VxRkOJDolkin Craghelm
WZQlOQOlthran Craghelm
YfAxOMBelia Thundergranite
bZAvOMOlmin Burningbeard
bdCUOMUlbrek Firehand
cXBvOMRegnus Thundergranite
fOG9OGIronforge Guard
w7ICOHSara Balloo
ykDtOGIronforge Guard
7NQXOKGwina Stonebranch
7tPjOKReyna Stonebranch
8CfAOGIronforge Guard
8EbtOGIronforge Guard
81QWORNissa Firestone
93ftOKSenator Barin Redstone
]],
    [-20004] = [[
HifaN/Ironforge Guard
HreIN/Jordan Stilwell
JCakN/Ironforge Guard
OiarN/Ironforge Guard
UcfbN+Ironforge Guard
VjAOONGrand Mason Marblesten
WQX5N/Ironforge Guard
YmZDOAIronforge Guard
Y9C6OILyesa Steelbrow
Z9DUOIJondor Steelbrow
fCGyOGIronforge Guard
goRGOGIronforge Guard
igJQOGIronforge Guard
kGSiOGIronforge Guard
mDNTOJAuctioneer Lympkin
nHBOOIPithwick
nNO7OJAuctioneer Redmuse
nfABOIBryllia Ironbrand
ofBGOIFillius Fizzlespinner
q/PTOJAuctioneer Buckler
raBUOGIronforge Guard
zBDaOGDolman Steelfury
zUQJOGIronforge Guard
zdDPOGGrenil Steelfury
1UFzOGIronforge Guard
2PG+OGLieutenant Rotimer
4FCaOISoleil Stonemantle
4uRYOGIronforge Guard
6XDTOIBailey Stonemantle
7hFQOIDinita Stonemantle
8pEPOIBarnum Stonemantle
81HdOQBromiir Ormsen
9THOOJMangorn Flinthammer
9/GjOJRaena Flinthammer
/lAKOKKing Magni Bronzebeard
/tT1OGBarim Jurgenstaad
]],
    [-19998] = [[
E1dyKVSprok
xPasKNNamdo Bizzfizzle
]],
    [-19013] = [[
fhIBLGChief Engineer Hinderweir VII
gTIeLGDeek Fizzlebizz
wpS+LGNillen Andemar
]],
    [-19011] = [[
JhRZLlMountaineer Stormpike
KZTkLXGothor Brumn
uZPELQMountaineer Rockgar
]],
    [-19007] = [[
VWLOOHGnome Engineer
ZgLYOHGnome Engineer
bmSdOHGnome Engineer
cCSTOHIronforge Mountaineer
csLHOHGnome Engineer
igK4OHGnome Engineer
m8LUOHGnome Engineer
ukIHOHIronforge Mountaineer
wuJUOHIronforge Mountaineer
3mILOHIronforge Guard
/cLfOIIronforge Mountaineer
]],
    [-19006] = [[
FRfjOGLomac Gearstrip
KFdlOGBubulo Acerbus
q3b6OHLaris Geardawdle
5PctOHLibrarian Mae Paledust
6FaKOHHistorian Karnik
6NdCOHProspector Stormpike
85aXOHAdvisor Belgrum
9TdfOHKrom Stoutarm
]],
    [-19005] = [[
APE9OGTally Berryfizz
APFPOGVosur Brakthel
BQb8OGIronforge Guard
BxFVOGSoolie Berryfizz
ERbxOGDeliana
HBCbOGGnoarn
HTCEOGTinkmaster Overspark
HgejOGIronforge Guard
H6aSOGIronforge Guard
IAPfOGIronforge Guard
JFC2OKHigh Tinker Mekkatorque
KPByOGMaster Mechanic Castpipe
KtP8OGGryth Thurden
LRM8OGCenarion Emissary Jademoon
M5DrOGKlockmort Spannerspan
NvLuORGimble Thistlefuzz
N3LOOKThonys Pillarstone
OJKdOKElise Brightletter
PZD8OGJemma Quikswitch
PrKeOKTilli Thistlefuzz
QJLIOKThargen Heavyquill
QPVEODIronus Coldsteel
QRDJOGSpringspindle Fizzlegear
RFEHOGTrixie Quikswitch
RPVbODGrumnus Steelshaper
RRTqODThurgrum Deepforge
RjTDODRotgath Stonebeard
RpDwOGGearcutter Cogspinner
RpWuODTormus Deepforge
SXTJODGroum Stonebeard
TBS3ODBengus Deepforge
TFTsODMyolor Sunderfury
YZLnOHEmrul Riknussun
YjS2OEBrombar Higgleby
ZpLbONDaryl Riknussun
bsNjOGIronforge Guard
cNfpOJBombus Finespindle
c6B6OGIronforge Guard
dRfCOJFimble Finespindle
e1fZOJBalthus Stoneflayer
fWPDOGIronforge Guard
gDcFOGMistina Steelshield
i/cKOIJormund Stonebrow
jBb8OPOutfitter Eric
jfPkOGFarseer Eannu
j7QPOGFarseer Javad
kXcXOIPoranna Snowbraid
k9bfOIUthrar Threx
mPY8OHBurbik Gearspanner
m/T4OJGolnir Bouldertoe
nBVYOJGeofram Bouldertoe
xPBsOHHigh Explorer Magellas
1fT5ONFenthwick
15SiONOrmyr Flinteye
2HTcOGHulfdan Blackbeard
2kMvOGIronforge Guard
3nSeOLTynnus Venomsprout
4Qf4OGIronforge Guard
49VQOFRansin Donner
9fXuOFLago Blackwrench
/3VTOQAlexander Calder
]],
    [-19004] = [[
AvA4OKRoyal Historian Archesonus
BIKSOGIronforge Guard
CUBuOGIronforge Guard
FZTaOGArtilleryman Sheldonore
FbUYOGGwenna Firebrew
F1U3OGInnkeeper Firebrew
GSApOGIronforge Guard
eVAcOJGretta Finespindle
lBH1OJGinny Longberry
0rP8OGHarick Boulderdrum
0tQTONBingus
4gL7OHIronforge Guard
5nLfOdTiza Battleforge
7hN4OFToldren Deepiron
9lOqOFBraenna Flintcrag
+ZL9OFDink
+lPAOdTheodrus Frostbeard
+vL3OFBink
+vPiOdMuiredon Battleforge
]],
    [-18007] = [[
MORnOIIronforge Mountaineer
MsReOIIronforge Guard
b2Z6ONIronforge Mountaineer
]],
    [-18005] = [[
AlXTOQGrimnur Stonebrand
AvaVOIHjoldir Stoneblade
A9UTOJThistleheart
BHXLOJTansy Puddlefizz
BrSuOGJubahl Corpseseeker
CPVCOJBriarthorn
CTUkOJGerrig Bonegrip
E1G2OHLyon Mountainheart
]],
    [-18004] = [[
AXNmOFMilstaff Stormeye
AxM0OFJuli Stormkettle
BjNLOdNittlebur Sparkfizzle
BlP8OHBrandur Ironhammer
BzAkOJMaeva Snowbraid
C5A/OQIngrys Stonebrow
C9PXOdValgar Highforge
DVIMONTymor
DzOiOHBeldruk Doombrow
E7C2OITalvash del Kissel
]],
    [-16012] = [[
cMcaGdSpirit Healer
]],
    [-16006] = [[
bsDbI5Ironforge Mountaineer
eyC1I5Ironforge Mountaineer
]],
    [-16004] = [[
/7XZGhFremal Doohickey
]],
    [-16003] = [[
vZT3GVAdam Lind
9hD8GZVincent Hyal
]],
    [-15008] = [[
+DGsIFProspector Whelgar
+XGLIFMerrin Rockweaver
]],
    [-15004] = [[
DBYAGaInnkeeper Helbrek
ERYgGaMikhail
FVZpGaKersok Prond
FfYlGaGlorin Steelbrow
GnXQGhArchaeologist Flagongut
HzYzGaTapoke "Slim" Jahn
INZDGhSamor Festivus
LbY4GaBethaine Flinthammer
LtePGZShellei Brondir
L5W/GaFirst Mate Fitzsimmons
XbSUGaSida
XfQ7GbGruham Rumdnul
XnbzGcRed Jack Flint
a5cVGrCaptain Stoutfist
e9bHGaValstag Ironjaw
f9XvGbNeal Allen
l3XPGbHarlo Barnaby
/zT1GdTarrel Rockweaver
]],
    [-15003] = [[
TTFgGYHarold Riggs
TtEWGYKarl Boran
cXX5GVLudin Farrow
izGJGbDewin Shimmerdawn
mPFUGgJennabink Powerseam
mPGAGbTelurinon Moonshadow
viE7GfPinto
wjC/GaUnger Statforth
]],
    [-14014] = [[
7oUXHQSpirit Healer
]],
    [-14008] = [[
IXJ8IDOrmer Ironbraid
]],
    [-14004] = [[
5QWYGRSpirit Healer
]],
    [-13011] = [[
QpL6GaRethiel the Greenwarden
]],
    [-13010] = [[
HQQQGjSpirit Healer
XxNRGfEinar Stonegrip
i/LzGaKixxle
]],
    [-13006] = [[
LHBgGZTerl Arakor
]],
    [-12007] = [[
dqEqGaSpirit Healer
]],
    [-12006] = [[
1PK8GZWenna Silkbeard
1hG1GaFradd Swiftgear
]],
    [-11010] = [[
odepHeDark Iron Entrepreneur
pNN2HgLongbraid the Grim
pZOkHgMotley Garmason
pfNQHgRhag Garmason
p3MmHgAshlan Stonesmirk
]],
    [-10010] = [[
QRNXHgComar Villard
y1RFHbFoggy MacKreel
]],
    [-9009] = [[
55apGZCaptain Steelgut
7ZbQGZProfessor Phizzlethorpe
7/bUGZDoctor Draxlegauge
]],
    [-9008] = [[
ulEpGWLolo the Lookout
1xAEGTFirst Mate Nilzlix
2bCZGTShakes O'Breen
]],
    [-7008] = [[
9raUHUDeneb Walker
]],
    [-6013] = [[
3SR1G1Spirit Healer
]],
    [-6012] = [[
bJEmGwKinelory
blE1GxQuae
]],
    [-6011] = [[
RAX4HASpirit Healer
]],
    [-6008] = [[
vkAJHXSpirit Healer
]],
    [-5010] = [[
AJDxGmApprentice Kryten
AXEwGlJannos Ironwill
BBGuGmNarj Deepslice
BFCqGmVikki Lonsav
BVFaGlCaptain Nials
CLCeGmHammon Karwn
EZDPGmDrovnar Strongbrew
EnBvGmSkuerto
FtI0GmAndrod Fadran
J/FwGmCedrik Prose
N5FeGmField Marshal Oslight
OrChGmTargot Jinglepocket
O9FNGmSergeant Maclear
PZEzGmSamuel Hawke
SxDeGnSir Maximus Adams
]],
    [-5008] = [[
QJUdHoBrumn Winterhoof
]],
    [-4014] = [[
BTJUHPDoctor Gregory Victor
D9MkHPJun'ha
E7DcHJTor'gan
I1EOHJZaruk
S7F2HYUttnar
S7HkHXZengu
THMyHDGor'mul
TJFkHXDrum Fel
TxGTHYSlagg
WjNUHDMu'uta
X5G/HXTharlidun
YRGfHXKorin Fel
aRGRHZKeena
alK4HWUrda
b7HYHZInnkeeper Adegwa
cbGJHZGraud
sHJGHZDeathstalker Mortis
sRKBHaDeathmaster Dwire
snJgHaRutherford Twing
u9FvHZKosco Copperpinch
ypI6HbThe Black Bride
]],
    [-4006] = [[
e8HIHKSpirit Healer
]],
    [-4003] = [[
XJd6GXHal McAllister
efaNGXDonald Rabonne
e9a0GXLindea Rabonne
oDY1GbNeema
pFb8GaPhin Odelic
pNaDGjJaysin Lanyda
pvYpGbInnkeeper Anderson
qZbqGbWesley
qvUzGVBrewmeister Bilger
qxfcGcMarshal Redpath
q/ZZGbHuraan
rDVyGcChef Jessen
rpXEGcBarkeep Kelly
snXeGcLieutenant Farren Orinelle
sxXdGjRaleigh the Devout
zdZmGgNandar Branson
zhbDGfLoremaster Dibbs
0HYeGfRobert Aebischer
5hTpGfDarren Malvew
71fnGiBartolo Ginsetti
8HUlGfMerideth Carlson
9KTvGfPinto
]],
    [-4002] = [[
oxEyGdMagistrate Henry Maleb
y7CWGhBront Coldcleave
+XAyGoSarah Raycroft
+hBlGjMicha Yance
]],
    [-3019] = [[
iFR7GVGorkas
jfYiGXKatoom the Angler
wXeJGaHuntsman Markhor
zNdGGdOtho Moji'ko
]],
    [-3018] = [[
kVJRGcRenn'az
kfDEGcLard
lxCyGsPrimal Torntusk
]],
    [-3016] = [[
7Lb3J5Elder Torntusk
]],
    [-3003] = [[
LwWAGpSpirit Healer
NNf+GrDarla Harris
]],
    [-3001] = [[
2wSRG/Hillsbrad Tailor
]],
    [-3000] = [[
q0IvG9Hillsbrad Apprentice Blacksmith
q0FwHBHillsbrad Apprentice Blacksmith
vkFfHCHillsbrad Apprentice Blacksmith
woOhHGSpirit Healer
zOC3HAHillsbrad Apprentice Blacksmith
2wG6HEHillsbrad Apprentice Blacksmith
3FE5HBBlacksmith Verringtan
54IpHGHillsbrad Apprentice Blacksmith
]],
    [-2999] = [[
nLSLHjDeathstalker Lesh
]],
    [-2996] = [[
hNUVHeLeo Sarn
]],
    [-2995] = [[
DNbJGhWallace the Blind
]],
    [-2018] = [[
4wbgH9Spirit Healer
]],
    [-2012] = [[
MFYsHxAtal'ai Exile
]],
    [-2008] = [[
YJVQHZGeorge Candarte
]],
    [-2006] = [[
GbX6HGDrull
QnGWHsTog'thar
UlExHoKris Legace
]],
    [-2000] = [[
nnCrHHStanley
]],
    [-1996] = [[
fyK3HlSpirit Healer
]],
    [-1995] = [[
X9bHGkDeathstalker Faerleia
l7a4GhPyrewood Tailor
phbrGjPyrewood Armorer
]],
    [-1994] = [[
Z/IgGiPyrewood Leatherworker
]],
    [-1012] = [[
OWDlIISpirit Healer
]],
    [-1007] = [[
+4YfJTRavenholdt Assassin
++Y8JcRavenholdt Assassin
/5YpJTMyrokos Silentform
]],
    [-1004] = [[
YXTmHJOtt
0HNuHIMallen Swain
0XPVHJKeeper Bel'varil
01O7HJMagus Wordeen Voidglare
1BLBHGAdvisor Duskingdawn
1JGVHJDaryl Stack
11IYHIKrusk
15K0HGMelisara
4PKUHHDeathguard Humbert
5zLGHHKayren Soothallow
67MGHITheodore Mont Claire
67M5HHDeathguard Samsa
7ADgHISpirit Healer
7JF0HINovice Thaivand
7nN3HITallow
77OfHIAranae Venomblood
8fI+HIDerak Nightfall
9rO0HKSerge Hinott
95PKHKUmpi
+XPkHKApothecary Lydon
+dMKHJChristoph Jeffcoat
+hKNHJInnkeeper Shay
/TKqHJMonika Sengutz
]],
    [-1002] = [[
59X2ITThanthaldis Snowgleam
77XzITLieutenant Haggerdin
]],
    [-997] = [[
ZTGhHQDalaran Brewmaster
qHHAHQDalaran Miner
]],
    [-11] = [[
23alIwGilveradin Sunchaser
25ZeIxRhapsody Shindigger
7BJiIEJalinde Summerdrake
]],
    [-9] = [[
9LMUIUClaira Kindfeather
/vSbIIAmbassador Rualeth
]],
    [-8] = [[
ywGLIiWildhammer Sentry
/cBvI7Wildhammer Sentry
]],
    [-7] = [[
ALaWJcFahrad
B1VFJOZan Shivsproket
DpUfJOSmudge Thunderwood
DsXeJURavenholdt Guard
EiaEJSRavenholdt Guard
F0WYJURavenholdt Guard
GuVPJcRavenholdt Assassin
G5U1JcLord Jorach Ravenholdt
HqZ2JRRavenholdt Guard
]],
    [-6] = [[
+tILHHBath'rah the Windwatcher
]],
    [-4] = [[
ArUwHLZarise
ynZ1InHenchman Valik
]],
    [-2] = [[
A9VuITMirvyna Jinglepocket
DvToITProspector Stonehewer
]],
    [-1] = [[
OxBPIRSergeant Durgen Stormpike
ZNJIIQGrumbol Grimhammer
]],
    [0] = [[
Ivf+G6Archmage Ansirem Runeweaver
]],
    [6] = [[
89NaIeLilly
]],
    [986] = [[
9DNnIFHoming Robot OOX-09/HL
]],
    [988] = [[
3FVTI1Gigget Zipcoil
8XV6I2Ruppo Zipcoil
]],
    [989] = [[
BvHPILRin'ji
]],
    [991] = [[
BLOYIHKerr Ironsight
D+P+IIWildhammer Sentry
G0XZIJWildhammer Sentry
HoVAIJWildhammer Sentry
MfVyIKKillium Bouldertoe
QtTuILFraggar Thundermantle
REJoIaSpirit Healer
TbajIUHarggan
WxXAH5Agnar Beastamer
XnasICDrakk Stonehand
YZbJICNioma
aba+IJDoran Steelwing
fNV/IJTruk Wildbeard
j7XCIUInnkeeper Thulfram
]],
    [992] = [[
AmExJCWildhammer Sentry
B2AnI7Wildhammer Sentry
CpCTI8Falstad Wildhammer
GhF1JSGuthrum Thunderfist
H2BhJCWildhammer Sentry
J+FOJTWildhammer Sentry
RTMMJWGryphon Master Talonaxe
]],
    [995] = [[
1tcfH8Corporal Teeka Bloodsnarl
]],
    [996] = [[
czCeH9Voggah Deathgrip
iZF/H+Jekyll Flandring
kNH/H/Warmaster Laggrond
ltI4H/Dillord Copperpinch
]],
    [1001] = [[
4TLSG3Archmage Cedric
]],
    [1005] = [[
xQeJIUSilverpine Deathguard
2ffvIUKaros Razok
6Wa9IRSilverpine Deathguard
]],
    [1006] = [[
yoCiIRSilverpine Deathguard
3CHfIPSpirit Healer
6vN/IOMura Runetotem
7/N+IOPatrice Dwyer
87LRIODeathguard Podrig
/PLxH5Sebastian Meloche
/vMjIOInnkeeper Bates
]],
    [1007] = [[
rnLOGfTiev Mordune
]],
    [1985] = [[
QYBpIISpirit Healer
]],
    [1995] = [[
GbYUH6Usha Eyegouge
]],
    [1996] = [[
q5QEI8Gol'dir
]],
    [2005] = [[
CwclIZSilverpine Deathguard
FBYPH+Astor Hadren
]],
    [2006] = [[
AbLIINSarah Goode
BFMdH5Guillaume Sorouy
CJIXIPShadow Priest Allister
CnLRH5High Executor Hadrec
CnOiIOApothecary Renferrel
DbLaH5Advisor Sorrelon
EBMUH5Andrew Hilbert
FhLXH5Johan Focht
HED1IUSilverpine Deathguard
JZIXIREdwin Harly
KNHOISDalar Dawnweaver
KRIBIRGwyn Farrow
NlC8IVNadia Vernon
N9EEIVAndrea Boynton
O5FEIVAlexandre Lefevre
UuHMIXSilverpine Deathguard
]],
    [2994] = [[
hiCYHHSpirit Healer
oFNXHRBibilfaz Featherwhistle
ptKtHPNathaniel Dumah
sDJsHPFlint Shadowmore
sFNGHQHigh Priestess MacDonnell
sHNdHRAnchorite Truuen
tfMiHPLeonard Porter
vbOkHSCommander Ashlam Valorfist
vrNhHRAlexia Ironknife
xTOxHTAlchemist Arbington
xnKiHQWeldon Barov
xtN1HRArgent Quartermaster Lightspark
ywMzHRArgent Defender
y7NIHRArgent Officer Pureheart
]],
    [2997] = [[
S5cXIcRizz Loosebolt
]],
    [2998] = [[
BncFIpBro'kin
FsLrIZSpirit Healer
]],
    [3989] = [[
OfeQHMBaker Masterson
TAcVHNCaer Darrow Citizen
esf2HMCaer Darrow Citizen
1ucpHqCaer Darrow Guardsman
2hYyHrMagistrate Marduke
3QbUHqCaer Darrow Guardsman
5ZarHsEva Sarkhoff
5faeHsLucien Sarkhoff
]],
    [3990] = [[
IIC7HMCaer Darrow Guardsman
KAFBHMCaer Darrow Guardsman
ReD6HNCaer Darrow Citizen
SnEhHNCaer Darrow Horseman
Z8ViHLCaer Darrow Citizen
eJGeHOMagnus Frostwake
g2WCHMCaer Darrow Citizen
tjSjHNArtist Renfray
x1GsHZJoseph Dirte
1kSQHNSpirit Healer
]],
    [3993] = [[
WjL0HUMarlene Redpath
bvDEHRMyranda the Hag
]],
    [3998] = [[
0PYXHAElysa
]],
    [4001] = [[
3iKGFQRoyal Dreadguard
6kEMFQRoyal Dreadguard
/ZICFUSharlindra
]],
    [4008] = [[
jvB/GVKillian Sanatha
]],
    [4985] = [[
ZGRYHdSpirit Healer
sFecHnPamela Redpath
]],
    [4992] = [[
6RTRHNMulgris Deepriver
]],
    [4995] = [[
rFAcHVJeziba
rMAAHVChromie
]],
    [5000] = [[
bdPWFSEstelle Gendry
ehSoFSElizabeth Van Talen
fBR3FSFranklin Lloyd
f1HWFSGregory Charles
gdSzFSGraham Van Talen
iLIlFSCarolyn Ward
i9G9FSMiles Dexter
jWUAFSKor'kron Overseer
m5I/FSMennet Carkad
nYQnFSKor'kron Overseer
rEONFTKor'kron Overseer
umMKFTKor'kron Overseer
zSKdFSKor'kron Overseer
zhaHFSJonathan Chambers
2zZAFSKillian Hagey
3BGoFSWalter Soref
39ZIFSJoseph Moore
4BYFFSDan Golthas
4VYzFSGillian Moore
5lY/FSArthur Moore
6EIhFSKor'kron Overseer
9PVaFSMary Edras
]],
    [5001] = [[
AQOXFQRoyal Dreadguard
AxKXFUAleric Hawkins
B7JsFUBragor Bloodfist
CnHhFXLady Sylvanas Windrunner
ElH4FWAmbassador Sunsorrow
EvHmFWChampion Cyssa Dawnrose
FsPhFNRoyal Dreadguard
GkCkFQRoyal Dreadguard
JMEZFQHorde Warbringer
JWT5FTRoyal Dreadguard
KHEwFQRex Pixem
LqM0FQRoyal Dreadguard
NZIHFQMagistrix Erembria
PaGxFQRoyal Dreadguard
QwWyFYRoyal Dreadguard
ZgWIFbRoyal Dreadguard
bGUsFDKor'kron Overseer
bVLaFOAndron Gant
d/PIFOAlgernon
eLQEFODoctor Marsh
e7VQFADoctor Martin Felben
gHUPE7Chemist Fuely
gHT2E7Doctor Herbert Halsey
hMUrFZRoyal Dreadguard
hqYBFDKor'kron Overseer
ibVmE7Theodore Griffs
iwQoE7Kor'kron Overseer
jPSvE7Chemist Cuely
j4IaFSKor'kron Overseer
kLSVE7Thersa Windsong
mnSmE7Master Apothecary Faranell
nhSeE7Overseer Kraggosh
n8ROFWRoyal Dreadguard
oGLzFSKor'kron Overseer
otRBE7Apothecary Zinge
piT8E7Kor'kron Overseer
szH1FdParqual Fintallas
tgNWFVRoyal Dreadguard
w4PCFVRoyal Dreadguard
xvXsFRGanoosh
ynCOFSLavinia Crowe
z5CVFSThaddeus Webb
07CJFSMalcomb Wynn
1kSNFSKor'kron Overseer
49DdFSMargaux Parchley
5bC+FSIckabod Pimlen
62TuFSKor'kron Overseer
9/G2FSAlessandro Luca
+VMsFTKeeper Bel'dugur
]],
    [5004] = [[
CrWlHFRane Yorick
IhWvHLQuinn Yorick
gbISHGDeathstalker Erland
]],
    [5997] = [[
elEsHLMickey Levine
hzGJHKShadow Priestess Vandis
jRESHLBardu Sharpeye
kJGBHKAlexi Barov
mNFHHKMehlar Dawnblade
wlDGHLTimothy Cunningham
yREoHMWerg Thickblade
y4MAG9Spirit Healer
19EwHMApothecary Dithers
4NFmHMHigh Executor Derrington
7CFPHMArgent Defender
73FQHLArgent Officer Garush
+LE3HLArgent Quartermaster Hasana
]],
    [6000] = [[
BncJFXAuctioneer Leeka
Bnf5FXAuctioneer Epitwee
B8b0FlKor'kron Overseer
DlS9FSEzekiel Graves
F0elHHKor'kron Overseer
GFQOFSNathaniel Steenwick
GdQtFSCharles Seaton
HNaMFlEleanor Rusk
KxXfFXAuctioneer Stockton
LdYlFlEdward Cairn
NxaAFZMerill Pleasance
NyZfHHKor'kron Overseer
N1ZjFZChristopher Drakul
N3eCFcWilliam Montague
OnZbFZEdward Remington
O1cFFSJeremiah Payson
O9ehFcOphelia Montague
O/dgFcMortimer Montague
P/eFFcRandolph Montague
QbZcFZRoyal Overseer Bauhaus
SbXZFXAuctioneer Yarly
TCXpFlKor'kron Overseer
WrQTFSSalazar Bloch
W/ZkFlThomas Mordan
Y3SHFSJorah Annison
Y3b6FlInnkeeper Norman
ZVcSFlAnya Maulray
cDcBFXAuctioneer Cain
cLf7FXAuctioneer Naxxremis
gNUWFSAndrew Brownell
g7VhFSOran Snakewrithe
i4IXFSKor'kron Overseer
jdMYFSArmand Cromwell
kRL9FSLizbeth Cromwell
kXYSFSJosef Gregorian
klZKFSRhiannon Davis
lPYgFSMillie Gregorian
lvZHFSVictor Ward
mJXyFSLucille Castleton
mtXNFSRalston Farnsley
nNYxFSSheldon Von Croy
plZ2FSSydney Upton
p6KEFSKor'kron Overseer
qZZuFSZane Bradford
r5HJFSCarendin Halgar
uqMGFTKor'kron Overseer
yJFOFVJosephine Lister
ySN3FTKor'kron Overseer
12QQFSKor'kron Overseer
5lIVFiBethor Iceshard
6CThFSKor'kron Overseer
7xGXFTMartha Strain
7/FxFTKaal Soulreaper
8HCiFhRichard Kerwin
8JJ4FVHannah Akeley
8jILFiLexington Mortaim
9FFgFTLuther Pickman
9vHcFTGodrick Farsan
/DHMFTKaelystia Hatebringer
/3GrFTPierce Shackleton
]],
    [6001] = [[
ElAPFlFelicia Doan
FmUsFSKor'kron Overseer
GNMYFSMartha Alliestar
GXAmFlGenavie Callow
HNLhFSKatrina Alliestar
HtCaFlPatrick Garrett
HxBSFlMichael Garrett
JAD/FlKor'kron Overseer
LLEoFXAuctioneer Rhyker
NnCoFZEunice Burch
N8CkHHKor'kron Overseer
QhCbFZRonald Burch
RFCyFZRaleigh Andrean
SnDaFlGordon Wendham
SrEmFXAuctioneer Tricket
UDD0FlLouis Warren
V9CDFlTimothy Weldon
W3CoFlVelora Nitely
XdLjFSAbigail Sawyer
XnCZFlWalter Ellingson
YtAmFlLauren Newcomb
YwUuFSKor'kron Overseer
ZjJ9FSBrom Killian
ZrAVFlDaniel Bartlett
aZJIFSSarah Killian
dZNpFTJoanna Whitehall
gEbZGEKor'kron Overseer
glGyFSGeoffrey Hartwell
g9GnFSBenijah Fenner
hDIaFSArchibald
hXGZFSFrancis Eliot
j8TrFSKor'kron Overseer
kfDrFSJames Van Brunt
lXDgFSSamuel Van Brunt
m6VhGQKor'kron Overseer
m7E/FSBasil Frye
nLDOFSMirelle Tremayne
qeRmFSKor'kron Overseer
qrB7FSNicholas Atwood
sXSwFSSergeant Rutger
suT4GQKor'kron Overseer
zZP5FSLysta Bancroft
3GLhFSKor'kron Overseer
3PUGFXFather Lazarus
4yJFFSKor'kron Overseer
51UTFXBaltus Fowler
6FSEFXAelthalyste
7VJqFSDerek the Undying
79TMFXAngela Curthas
9HU3FXChristoph Walker
+HSOFXFather Lankester
]],
    [6003] = [[
7UAGHISpirit Healer
]],
    [6006] = [[
h/RyIJUndertaker Mordo
]],
    [6985] = [[
xUXsIISpirit Healer
]],
    [6987] = [[
TvOaINNathanos Blightcaller
]],
    [6989] = [[
lzfyHNFrax Bucketdrop
]],
    [6991] = [[
MMTSHTSpirit Healer
]],
    [6995] = [[
GTFrHRJanice Felstone
]],
    [7000] = [[
FbHDFhAnastasia Hartwell
G2bZHMSpirit Healer
5lJQG1Deathguard Linnea
6lJmGzShelene Rhobart
7RItGyRand Rhobart
+PHLGyMartine Tramblay
]],
    [7006] = [[
LDEJHxHarold Raims
LNNIHyKayla Smithe
LPMLHxVenya Marthand
LxMkHxMaximillion
MnERHxBlacksmith Rand
M1M/HyShadow Priest Sarvis
N3McHxIsabella
N7M1HxNovice Elreth
OFLdHxDark Cleric Duesten
ONFjHvExecutor Arren
Q3EGHuArchibald Kava
Q7DaHuDavid Trias
RnCiHvDannal Stern
ShEzHuJoshua Kien
WkNMHuSpirit Healer
]],
    [7979] = [[
Q6JoHiSpirit Healer
y1D4HnQuartermaster Miranda Breechlock
z/EyHmDuke Nicholas Zverenhoff
0VEZHnCarlin Redpath
1DEoHnBetina Bigglezink
1TG1HiCraftsman Wilhelm
2/FZHnEmissary Whitebeard
3dD0HnKhaelyn Steelwing
5KGVHpRimblat Earthshatter
5SF7HpRayne
8JEdHrHuntsman Leopold
8bE1HrRohan the Assassin
+BEYHrArchmage Angela Dosantos
+DEwHrScarlet Commander Marjhan
+PFBHrMataus the Wrathcaster
+sERHrCommander Eligor Dawnbringer
+vEnHrFather Inigo Montoy
/PD3HrJessica Chambers
/PDCHsKorfax, Champion of the Light
/jJ4HiPackmaster Stonebruiser
/3IzHiSmokey LaRue
/9DUHsLord Maxwell Tyrosus
]],
    [7980] = [[
BQMnHbSpirit Healer
]],
    [7988] = [[
o+SbH8Spirit Healer
]],
    [7999] = [[
/ZfwGnClyde Kellen
]],
    [8000] = [[
BpeNH0Hin Denburg
xhd+GyNurse Neela
yRdmG5Gretchen Dedmar
ypfHG5Ageron Kargal
zLffG5Gina Lang
zNfVGyYvette Farthing
ztdzGyAustil de Mon
0NdJG5Cain Firesong
0xfSG5Rupert Boch
1leiGyColeman Farthing
2Td2GyRatslin Maime
2TfYG5Dark Cleric Beryl
3ZenGyInnkeeper Renee
3xeXG5Marion Call
7DeRG5Vance Undergloom
7le+G5Claire Willower
8NebGrDeathguard Gavin
8PdSGrCaptured Mountaineer
9HdIGrCaptured Scarlet Zealot
97ezGsDeathguard Royann
]],
    [8001] = [[
ChMuHjMeefi Farthrottle
EBEEHxZapetta
tNHhG1Oliver Dwor
vJFOGzWilliam Saldean
vdHCG1Abe Winters
xlGhGzEliza Callen
ynJAGzZachariah Post
zNBtGyMrs. Winters
zfHzGzVelma Warnam
0xLYG0Apothecary Johaan
05HGGzDeathguard Morris
07CcGzAbigail Shiel
2TLdG0Carolai Anise
2hIFGyMorganus
21JdGzFaruza
3rC/GzDeathguard Burgess
4PERGzDeathguard Cyrus
5hE8GzExecutor Zygand
77SaGyDeathguard Dillinger
8FQfGyDeathguard Lawrence
]],
    [8002] = [[
bVSFGzConstance Brisboise
dPSHGzBowen Brisboise
wDMOGxDeathguard Abraham
]],
    [8004] = [[
ndUEGwDeathguard Simmer
]],
    [8005] = [[
TrDPHGCalvin Montague
]],
    [8977] = [[
LLbVMOGrimwing
NKcHMOSpirit Healer
PENuInSpirit Healer
PbZ7MODread Commander Thalanor
S3d7MPSiouxsie the Banshee
yjcGMJLady Alistra
]],
    [8978] = [[
U1GkM1Gangrenus
W/FiM1Alchemist Karloff
ZLIeM1Fester
bfNcMJAmal'thazad
jfJ4M1Corpulous
37KWMJLord Thorval
]],
    [8979] = [[
AzDYHsLeonid Barthalomew the Revered
BYIxHiArgent Medic
CfI4HiJase Farlane
CpGpHiDispatch Commander Metz
DVLiHiEmissary Gormok
GHKqHiGeorgia
]],
    [9000] = [[
GneUGsSelina Weston
]],
    [9001] = [[
AfBJG3Magistrate Sevren
LIdmGxSpirit Healer
]],
    [9984] = [[
UUKIH6Spirit Healer
diMFH0Argent Medic
]],
    [9990] = [[
cBKNHZTirion Fordring
]],
    [9992] = [[
AldAGyKirsta Deepshadow
]],
    [9993] = [[
YsIhINSpirit Healer
]],
    [9997] = [[
KwdIHpSpirit Healer
]],
    [9999] = [[
DrZ9GyGunther Arcanus
]],
    [10989] = [[
cRI6H+Egan
d7I6H+Augustus the Touched
]],
    [10994] = [[
fpSPI3Highlord Taelan Fordring
]],
    [11981] = [[
MeHIH1Spirit Healer
]],
    [11983] = [[
nnMOHyKriss Goldenlight
oDL8HyAurora Skycaller
]],
    [11988] = [[
+TJhI2Eris Havenfire
]],
    [12982] = [[
IpULIQAdon
]],
    [12986] = [[
J7ZhIhAnthion Harmon
]],
    [12987] = [[
EEMgIfSpirit Healer
]],
  },
  [1] = {
    [-41017] = [[
yvEEFrMeridith the Mermaiden
]],
    [-37011] = [[
NXHnGkProspector Gunstan
]],
    [-37010] = [[
ulSYGZTooga
]],
    [-36011] = [[
p8LZG1Spirit Healer
]],
    [-35019] = [[
hRNxGSWinkey
]],
    [-35018] = [[
bBdIG9Homing Robot OOX-17/TN
]],
    [-34019] = [[
o7eUC/Galgrom
uVd8C8Bortega
4JdjDDYarley
]],
    [-34018] = [[
sVAOC8Alurmi
]],
    [-34017] = [[
cmTqC/Andormu
]],
    [-34015] = [[
cObAGdSpirit Healer
]],
    [-33019] = [[
z7a6GQAnachronos
]],
    [-33017] = [[
TAMuDEAndormu
]],
    [-32998] = [[
4TTTFICenarion Scout Landion
]],
    [-32019] = [[
HvLMGzSteward of Time
ITAmF3Alexston Chrome
Lcf4ETSpirit Healer
]],
    [-32016] = [[
zHeDGiMarvon Rivetseeker
]],
    [-31997] = [[
3MCRGPSpirit Healer
]],
    [-31996] = [[
qZLeGTFrankal Stonebridge
svJdGVRutgar Glyphshaper
]],
    [-31994] = [[
eLMPGoJonathan the Revelator
0uCkGUSpirit Healer
]],
    [-31020] = [[
u+RqGWSpirit Healer
]],
    [-31012] = [[
vQHbG5Spirit Healer
]],
    [-31009] = [[
X7XVCSTorwa Pathfinder
l7ZWCCMor'vek
]],
    [-30000] = [[
ZVYnGcHermit Ortell
]],
    [-29998] = [[
e3doF+Shadow Priestess Shai
hBZ2GAKrug Skullsplit
jtbZGAMerok Longstride
]],
    [-29997] = [[
ajANF+General Kirika
]],
    [-29020] = [[
RHclGQZalashji
]],
    [-29016] = [[
3bUNGZDon Carlos
4ATwGZSpirit Healer
8Jf+GZSpigot Operator Luglunket
/7etGZDirge Quikcleave
]],
    [-29015] = [[
uPEgGRAuctioneer Beardo
wiDSGPGadgetzan Bruiser
wmMIGZGadgetzan Bruiser
woFvGPGadgetzan Bruiser
xzMuGYBera Stonehammer
zeHqGZGadgetzan Bruiser
0oFNGPGadgetzan Bruiser
2VA6GZQizzik
2vBlGZGimblethorn
35IxGZKrinkle Goodsteel
38MiGYGadgetzan Bruiser
4CCKGZGadgetzan Bruiser
4nJNGZTrenton Lighthammer
5YKTGZGadgetzan Bruiser
5nJhGZDerotain Mudsipper
5pF0GaMarin Noggenfogger
6wDbGZGadgetzan Bruiser
7VALGZChief Engineer Bilgewhizzle
98OdGaGadgetzan Bruiser
/oAKGZGadgetzan Bruiser
]],
    [-29010] = [[
2QPIC2Spirit Healer
]],
    [-29006] = [[
SybbCLSpirit Healer
49SnCpRingo
]],
    [-29003] = [[
1TToCDKrakle
]],
    [-28995] = [[
9XOAGTJanela Stouthammer
/9MlGTCaptain Blackanvil
]],
    [-28994] = [[
D5WTE1Cenarion Scout Azenel
]],
    [-28019] = [[
b/GaGRTorta
u5DvGYProspector Ironboot
vFCeGYYorba Screwspigot
vfB1GYStoley
wfCSGYSecurity Chief Bilgewhizzle
]],
    [-28016] = [[
CRfzGZInnkeeper Fizzgrimble
C4d8GZGadgetzan Bruiser
IJdHGaAndi Lynn
29TkGvGaeriyan
]],
    [-28015] = [[
AFMHGZPikkle
AGKxGZGadgetzan Bruiser
BRB+GZLaziphus
B0FUGZGadgetzan Bruiser
CpLxGYQuinn
EbBOGZBuzzek Bracketswing
EjOiGZWrinkle Goodsteel
E+MXGYGadgetzan Bruiser
GpPCGZBlizrik Buckshot
HLJwGaBip Nigstrom
HNTlGlSenior Surveyor Fizzledowser
HqBQGYGadgetzan Bruiser
InMqGYVizzklick
JBACGZNixx Sprocketspring
JuDeGZGadgetzan Bruiser
J9NHGYShreev
KJAIGZMux Manascrambler
K3EcGZMax Luna
LIBPGZGadgetzan Bruiser
LUMlGYGadgetzan Bruiser
McFYGYGadgetzan Bruiser
NLNwGZAlchemist Pestlezugg
N1BFGaCurgle Cranklehop
N/BmGaJhordy Lapforge
OPMRGZSprinkle
PjH5GZTran'rek
TQEYGYGadgetzan Bruiser
T6F2GZGadgetzan Bruiser
UOLTGZGadgetzan Bruiser
VbR3GaRumsen Fizzlebrack
dEITGaGadgetzan Bruiser
etHkGaBulkrek Ragefist
gYH/GbGadgetzan Bruiser
]],
    [-28003] = [[
G9Q9CHPrecious
]],
    [-27999] = [[
NTMvGqAendel Windspear
]],
    [-27995] = [[
ARPgGTArcanist Nozzlespring
BxPJGTSergeant Carnes
F7MOGTMarshal Bluewall
bgA5GWSpirit Healer
]],
    [-27019] = [[
CJC4GYYeh'kinya
DNGkGZHaughty Modiste
FXF5GZGikkix
GZCtGZJabbey
tlR8GmNarain Soothfancy
]],
    [-26998] = [[
H3a5HHKania
I1b1G+Keyl Swiftclaw
K/bPG+Calandrath
LHaNG+Dirk Thunderwood
MRegG7Warden Haro
MxeIG7Vargus
M9aPG+J.D. Shadesong
N/YjG8Garon Hutchins
O1cZHINoggle Ficklespragg
QDedG6Windcaller Proudhorn
QzajG7Windcaller Yessendra
Q1a9G7Aurel Goldleaf
]],
    [-26997] = [[
SfJeHBHuum Wildmane
S/JsHBBor Wildmane
U5E5HEGeologist Larksbane
WAPlGySpirit Healer
XhJSHBKhur Hornstriker
ZXICHCScout Bloodfist
ZdJNHCRunk Windtamer
avF2HDBaristolth of the Shifting Sands
axGiHDSquire Leoren Mal'derath
bTDjHDWindcaller Kaldon
bbEAHEMishta
k3AhHqRifleman Torrig
mXA8HpCloud Skydancer
n5G+HJCommander Mar'alith
q/AMIRVish Kozus
]],
    [-26002] = [[
1gbwGUSpirit Healer
]],
    [-26000] = [[
bPLiI6Ralo'shan the Eternal Watcher
]],
    [-25016] = [[
krI2FVTrackmaster Zherin
lFenFVJinky Twizzlefixxit
oSdoFVGnome Pit Crewman
pteAFVKravel Koalbeard
qCfbFVGnome Pit Crewman
qvceFVFizzle Brassbolts
qzcCFVWizzle Brassbolts
rdS4FVZamek
rnPpFVSynge
sHfOFVGnome Pit Boss
tlSZFVGoblin Pit Boss
usQ2FVGoblin Pit Crewman
vnPYFVRiznek
wMTNFVGoblin Pit Crewman
yVQBFVRazzeric
zZWYFhRace Master Kronkrider
z3Q2FVPozzik
1NbOFVMagus Tirth
8Xa7FVQuentin
]],
    [-25015] = [[
rjAlFVBrivelthwerp
]],
    [-25008] = [[
E9JwCPA-Me 01
]],
    [-25005] = [[
ZbMKCDKarna Remtravel
k5WFC2Shizzle
w5cEDKMuigin
yjYuC/Quixxil
zjHjDvThe Etymidian
2jQEC+Larion
37Y8DESpraggle Frock
6ZUIC7Linken
8paiDNNergal
9cRKC3Spirit Healer
+lZfDJSpark Nilminer
/rYkDKPetra Grossen
/tXrDIHol'anyee Marshal
//WrDFGibbert
]],
    [-25002] = [[
AdYtGPLayo Starstrike
HZYIGPZannok Hidepiercer
]],
    [-24997] = [[
eNd2FoCenarion Scout Jalia
]],
    [-24994] = [[
8nepGtHighlord Demitrian
]],
    [-24016] = [[
G8eQFVSpirit Healer
]],
    [-24006] = [[
HkYwDcSpirit Healer
]],
    [-24005] = [[
AJY4DKDadanga
AVXaDIWilliden Marshal
ISSlDVGadgetzan Bruiser
IXRdDVGryfe
JwRDDWGadgetzan Bruiser
]],
    [-24004] = [[
btAzC3J.D. Collie
]],
    [-23014] = [[
LbWIFdMoktar Krin
]],
    [-22014] = [[
ZgQIFkSpirit Healer
]],
    [-22010] = [[
lHMEHpRau Cliffrunner
l1M/HpThalia Amberhide
mjMcHpInnkeeper Abeqwa
mpLsHpJandia
m1NTHpJawn Highmesa
pHP6HqTurhaw
p3OEHpAwenasa
r5RgHqMontarr
sROpHqCliffwatcher Longhorn
srS8HpStarn
uxLrHpMagistrix Elosai
vjUUHpHagar Lightninghoof
4PRjHqNyse
5lSuHpElu
]],
    [-21995] = [[
ZuVkGoSpirit Healer
]],
    [-21011] = [[
nlDYGJPrate Cloudseer
wHBIGJDorn Plainstalker
]],
    [-21010] = [[
DGYUFrSpirit Healer
]],
    [-21005] = [[
21HcHBPao'ka Swiftmountain
]],
    [-20016] = [[
ELSTG5Emberstrife
]],
    [-20006] = [[
xnT9FbWizlo Bearingshiner
zHTWFbMotega Firemane
1fVIFbKanati Greycloud
2pV/FdLaer Stepperunner
]],
    [-19994] = [[
rLYtHOHoming Robot OOX-22/FE
]],
    [-19013] = [[
4gXmGzSpirit Healer
6hS/G5Axle
8ZTcGzBrogg
]],
    [-19010] = [[
PlbCIEMyriam Moonsinger
]],
    [-19009] = [[
eXZIHkLakota Windsong
]],
    [-19008] = [[
9xYgHmBrave Moonhorn
]],
    [-19007] = [[
3gBwFnSpirit Healer
]],
    [-18013] = [[
BFOoGzRazbo Rustgear
EJUTGyKrixil Slogswitch
FDVjGzGizzix Grimegurgle
FjQVGzDrazzit Dripvalve
J5NGGzDyslix Silvergrub
]],
    [-18008] = [[
BfalHmGrish Longrunner
]],
    [-18004] = [[
U9dgFmFalfindel Waywarder
VHfYFnCaryssia Moonhunter
bjfVFpKristy Grant
dHf/FrRendow
dPetFoThyssiana
]],
    [-18003] = [[
cDDaF3Brienna Starglow
]],
    [-18000] = [[
e3dMHACawind Trueaim
k/eVG3Innkeeper Greul
oFfzG3Tarhus
uhYxGpShyn
vHWlGtOrwin Gizzmick
ydddGrBlaise Montgomery
yoaYGqCamp Mojache Brave
z/YSGrLoorana
0cTzGpCamp Mojache Brave
0lSXGqTalo Thornhoof
6QOmGxCamp Mojache Brave
6ZUIGqRuw
6/TdGpBronk
9EfkGqCamp Mojache Brave
/+BzHGCamp Mojache Brave
]],
    [-17999] = [[
TiIwGzCamp Mojache Brave
VGKMG0Camp Mojache Brave
ieFMG3Camp Mojache Brave
kaGuG4Camp Mojache Brave
rEAmG3Camp Mojache Brave
swOTHESpirit Healer
6FBtGpWitch Doctor Uzer'i
7HBEGqShyrka Wolfrunner
83CLGqHahrana Ironhide
9xBQGqKulleg Stonehorn
/VBmGqJangdor Swiftstrider
]],
    [-17997] = [[
fjLUHbKindal Moonweaver
gDLTHbJer'kai Moonweaver
]],
    [-17994] = [[
DwL9HuSpirit Healer
]],
    [-17991] = [[
5XC6GSZorbin Fandazzle
]],
    [-17988] = [[
CATtGZSpirit Healer
YlaqGfHarklane
Z3aKGfSavanne
f/TsGeAngelas Moonbreeze
hRUHGeTroyas Moonbreeze
llTbGnGinro Hearthkindle
vxWIGcXylinnia Starshine
yVMYGiLogannas
yZOWHLBethan Bluewater
zlZbGcScholar Runethorn
1HOUHLQuintis Jonespyre
1PMxGiKylanna Windwhisper
4nbLGeInnkeeper Shyria
49YQGeVivianna
5Pd+GeFaralorn
8hcwGeDulciea Frostmoon
8lW2GdAntarius
85ahGeMardrack Greenwell
]],
    [-17987] = [[
ZhASGeLatronicus Moonspear
ZjBLGeShandris Feathermoon
mZC6GfVestia Moonspear
7XBgGcFyldren Moonfeather
]],
    [-17016] = [[
1LEfGSNat Pagle
]],
    [-17009] = [[
ixDsHCProspector Khazgorm
vJNrHCDigger Flameforge
]],
    [-17002] = [[
DCPyG3Spirit Healer
]],
    [-17000] = [[
BTUeGyKrueg Skullsplitter
BUeLGqCamp Mojache Brave
Blb4GqSage Palerunner
CxRYGyOrik'ando
DFfKGqWorb Strongstitch
DaCTHGCamp Mojache Brave
EQSVGyCamp Mojache Brave
EddcGqHadoken Swiftstrider
GjUEGyJannos Lighthoof
/tMDHcAzj'Tordin
]],
    [-16999] = [[
BbBEGqSheendra Tallgrass
]],
    [-16988] = [[
BpeGGaPratt McGrubben
IzblGjJadenvis Seawatcher
OZP/GRBrannock
]],
    [-16987] = [[
D9NOGSPaige Felixe
EDNVGSErik Felixe
]],
    [-16019] = [[
PaXEGWTheramore Guard
UiUPGWTheramore Guard
U0RoGVTheramore Guard
XJSVGVDecedra Willham
YUQAGVTheramore Guard
ZITkGUDeserter Agitator
ZQQcGVDeserter Agitator
ZST3GUTheramore Guard
csSYGUTheramore Guard
o6QBGVTheramore Guard
pGPsGVDeserter Agitator
9rfuGZ"Dirty" Michael Crowe
]],
    [-16018] = [[
xcN8GdDeserter Agitator
x9CZGZPrivateer Groy
yFOCGdLieutenant Khand
3sHrGbDeserter Agitator
3yHlGaTheramore Guard
8SVyGaTheramore Guard
8gVnGaDeserter Agitator
8yaWGaPinto
+VT2GhTimothy Worthington
/JLeGaCharity Mipsy
]],
    [-16015] = [[
RpGjG6Moxie Steelgrille
]],
    [-16014] = [[
KPbsGxAndello Porter
O1X5G3Apprentice Garion
QHX4G3Tabetha
QMUKG3Spirit Healer
]],
    [-16012] = [[
ofZSHDBalos Jacken
]],
    [-16010] = [[
C9TlINMalgin Barleybrew
NxWFINCaptain Gerogg Hammertoe
]],
    [-16009] = [[
NvUbHqHeggin Stonewhisker
]],
    [-16008] = [[
esDyHwSpirit Healer
]],
    [-15019] = [[
DdcvGZMajor Mills
MwfaG+Theramore Guard
NodBGbTheramore Guard
QedSGbDeserter Agitator
n9M6GRBabs Fizzletorque
]],
    [-15018] = [[
AAD5GaDeserter Agitator
BFaSGbGregor MacVince
BXSIGdHelenia Olden
CxLTGbBaldruc
EJMSGbCassa Crimsonwing
FFFtGZCalia Hastings
FFNNGbLieutenant Nath
FiM+GbDeserter Agitator
JuXcGdDeserter Agitator
J2XPGdTheramore Guard
KddLGhCaz Twosprocket
KheAGhHans Weston
NSPlGeTheramore Guard
NheJGhMarie Holdston
NgPTGeDeserter Agitator
PHINGbJensen Farran
R+JuGbDeserter Agitator
UpSNHRArchmage Tervosh
WdUAHRPained
WfUrGvYsuria
WkTOHRLady Jaina Proudmoore
XLJeGcDoctor Gustaf VanHowzen
ZdHuGrCommander Samaul
aPGeGrCaptain Garran Vimes
aUXaGvTheramore Guard
aocbGbTheramore Guard
auXYGvDeserter Agitator
a8ciGbDeserter Agitator
cFIsGqCaptain Evencane
dlIrGqClerk Lendry
erHkGqAdjutant Tesoran
f5LHGcTorq Ironblast
g3L2GcPiter Verance
k1L1GcBrother Karman
lXGvGcDwane Wertle
nTbEGbLieutenant Aden
o2dFGbTheramore Guard
pIdXGbDeserter Agitator
r8bcGcTheramore Guard
wbNbGaGuard Kahil
wlT/GfGuard Byron
y5T2GeSmiling Jim
z6evGXDeserter Agitator
0qesGWTheramore Guard
1jU9GeMichael
11SyGeMorgan Stern
3tPHGeCraig Nollward
39RJGeInnkeeper Janene
4FQmGeBartender Lillian
4HTIGlIngo Woolybush
]],
    [-15017] = [[
RqATGbDeserter Agitator
SIAiGbTheramore Guard
ijBpGcUma Bartulm
izCiGbAlchemist Narett
jvCFGbBrant Jasperbloom
xUAvGXTheramore Guard
6EDeGaTheramore Guard
6IDtGaDeserter Agitator
]],
    [-15010] = [[
ilCpHVInspector Tarem
]],
    [-15007] = [[
3nB5IYBrine
]],
    [-14996] = [[
TTN7IwGriniblix the Spectator
]],
    [-14017] = [[
QgEoGXSpirit Healer
cpemGhCaptain Wymor
]],
    [-14012] = [[
07fbGyMudcrush Durtfeet
]],
    [-14001] = [[
mbOlH3Seer Graytongue
]],
    [-13992] = [[
/QdOGtSpirit Healer
]],
    [-13991] = [[
ILAPHPGregan Brewspewer
xhX+GoRockbiter
]],
    [-13013] = [[
ClZVGxOgron
]],
    [-13012] = [[
iLSTGxDraz'Zilb
onUBGz"Little" Logok
stXHGyKrog
stcuGzShardi
tbYxGyZulrg
t9ayGyBalandar Brightstar
wgDAGySpirit Healer
wzX9GzOverlord Mok'Morokk
xBQ6G0Tharg
0pVQGyOgg'marr
1xXRGzKrak
13feGyGhok'kah
2PWaGzDo'gol
3bfDGzNazeer Bloodpike
6DWrGzBalai Lok'Wein
8XdIGzZanara
]],
    [-12993] = [[
KxaeKGKalin Windflight
]],
    [-12992] = [[
xnaLG4Marli Wishrunner
]],
    [-12016] = [[
dzaUGy"Swamp Eye" Jarl
e7ZWGzMordant Grimsby
]],
    [-12014] = [[
sJdKGvPrivate Hendel
sZUNG8Captain Darill
tjUGG3Ithania
59T7GzSergeant Lukas
]],
    [-12003] = [[
E3esGrGreatmother Hawkwind
KKF5G9Minor Manifestation of Earth
]],
    [-12002] = [[
n1fzHFGrull Hawkwind
sldFHGKawnie Softbreeze
xhe6HGMeela Dawnstrider
xnebHGGart Mistrunner
]],
    [-12001] = [[
ewOQHTSpirit Healer
gzBQHGMoodan Sungrain
kLEGHGBronk Steelrage
kbFCHGMarjak Keenblade
mVEiHGVaria Hardhide
vbAuHGSeer Ravenfeather
v5FXHHHarutt Thunderhorn
whERHHChief Hawkwind
zpDyHHLanka Farshot
]],
    [-12000] = [[
BfImHfAntur Fallow
]],
    [-11991] = [[
2hEkG4Miblon Snarltooth
]],
    [-11990] = [[
5FcJHuShay Leafrunner
]],
    [-11017] = [[
ulD0GORenn McGill
]],
    [-11014] = [[
qZSfGz"Stinky" Ignatz
]],
    [-11005] = [[
WSUkGlSpirit Healer
]],
    [-10008] = [[
NgKAHsSpirit Healer
m5P3HxKrulmoo Fullmoon
nbR/HxRuga Ragetotem
ndRHHxGahroot
n7OxHxMahani
o9NwHxYonada
p9SpHwGrunt Logmar
qHTnHwMangletooth
r/U4HwOmusa Thunderhorn
sTPqHwJorn Skyseer
s/M7HwDranh
t7GiHxInnkeeper Byula
ubMZHwSanuye Runetotem
0ZKBHwKelsuwa
1JPVHwKirge Sternhorn
]],
    [-10003] = [[
d/bDGHBrave Rockhorn
ybZ3GLBrave Dawneagle
]],
    [-10002] = [[
bjL6GNBrave Rainchaser
ovP5GORuul Eagletalon
tROFGMJhawna Oatwind
wrUlGHInnkeeper Kauth
yvTbGHVira Younghoof
1BCAGHKrang Stonehoof
2pIUGKMull Thunderhorn
2/TrGHSeikwa
4DTvGHSkorn Whitecloud
4nO3GIBaine Bloodhoof
55QNGIVorn Skyseer
9FIqGLGennia Runetotem
/zHJGLHarken Windtotem
]],
    [-10001] = [[
0XCKGIUthan Stillwater
]],
    [-9015] = [[
yxW+HOGilthares Firebough
]],
    [-9010] = [[
M9XQHsDoan Karhan
OvXTHsTakar the Seer
]],
    [-9008] = [[
E1MkHwTatternack Steelforge
]],
    [-9003] = [[
GHX4GHBrave Leaping Deer
]],
    [-9002] = [[
BRJSGLNarm Skychaser
EHScGHVar'jun
E5ZNGHHarant Ironbrace
FLZwGHVarg Windwhisper
F9axGHMahnott Roughwound
GDO/GHHarb Clawhoof
HFOAGHKar Stormsinger
HHb1GHKennah Hawkseye
JnXcGHWunna Darkmane
KLcYGHPyall Silentstride
MVcLGHChaw Stronghide
NDb8GHYonn Deepcut
ODZeGHMoorat Longstride
PJNRGHZarlman Two-Moons
SnBGGJBrave Swiftwind
THSSGHMaur Raincaller
VBIZGIBrave Strongbash
elNoGMReban Freerunner
e9M5GLYaw Sharpmane
gwVQGLSpirit Healer
kXO4GNHarn Longcast
znKLGJAhab Wheathoof
]],
    [-8012] = [[
m+BiHsSpirit Healer
]],
    [-7994] = [[
TsYHHPSpirit Healer
]],
    [-7990] = [[
fFFnHRUthek the Wise
]],
    [-7989] = [[
q7aJGjSelendra
]],
    [-7017] = [[
UtCvGUKlannoc Macleod
]],
    [-7010] = [[
BNXBHsBeaten Corpse
]],
    [-7007] = [[
qVDVHsGrunt Dogran
]],
    [-6997] = [[
yNL3ICWarug
6qa6HqSpirit Healer
]],
    [-6989] = [[
DKE9HJSpirit Healer
nBeHHEWulan
]],
    [-6988] = [[
FbXxGVThalon
NBS+GVJinar'Zillen
O3OHGUDrulzegar Skraghook
SPRnGULui'Mala
TXEZGyRoon Wildmane
VpR6GYMai'Lahii
WjFEGxTukk
YVPaGYLah'Mawhani
cvAKGzHae'Wilani
h7OsG9Vark Battlescar
j7AhGuRokaro
mhOlGuMalux
uZFOG9Aboda
xxAFHBTaiga Wisemane
xzJyG/Innkeeper Sikewa
]],
    [-6016] = [[
uVF8GWMahren Skyseer
vvGDGWIslen Waterseer
]],
    [-6009] = [[
MwU4HvSpirit Healer
]],
    [-6005] = [[
u1SwIeTwizwick Sprocketgrind
]],
    [-6001] = [[
PTV1IxHolt Thunderhorn
PzWOIxSark Ragetotem
R3URIvKary Thunderhorn
ThV5IvTorm Ragetotem
UZTcIvUrek Thunderhorn
WxVdIvKer Ragetotem
ZZaBItHesuwa Thunderhorn
evQSIvMelor Stonehoof
e/aHItMosarn
f/OAIvSaern Priderunner
gzSlIvHenen Ragetotem
k9S9IvMagister Dalhyr
lsUlIvHorde Warbringer
lxRNIvKon Yelloweyes
lzXXIwFizim Blastwrench
l7TrIvMosha Starhorn
]],
    [-6000] = [[
67EzIRInnkeeper Pala
69N0ITKuruk
7tNTITPakwa
8LLjISShadi Mistrunner
9DP5IUKrumn
9dPbIUThrumn
9uSDISBluffwatcher
+ZLLIRAnsekhwa
/BKiIRJyn Stonehoof
]],
    [-5999] = [[
GxN5HPSeer Wiserunner
]],
    [-5996] = [[
9XZ3H9Cork Gizelton
]],
    [-5995] = [[
hZbIHNSmeed Scrabblescrew
]],
    [-5994] = [[
xvU0HqGurda Wildmane
ylVXHqFelgur Twocuts
]],
    [-5993] = [[
ZgV4HmSpirit Healer
]],
    [-5992] = [[
hpEXHOHornizz Brimbuzzle
]],
    [-5990] = [[
TTdsHuCavindra
]],
    [-5989] = [[
djTJIMThe Nameless Prophet
]],
    [-5019] = [[
1BKvGhLau'Tiki
]],
    [-5015] = [[
5fV5GoInnkeeper Wiley
87UMGnReggifuz
+BWnGnZizzek
/3S4GnCaptain Thalo'thas Brightsun
]],
    [-5014] = [[
zwNIHPSpirit Healer
]],
    [-5005] = [[
baSHGuSpirit Healer
gZflGULorekeeper Raintotem
]],
    [-5002] = [[
0hd4IvNara Wildmane
3pb7IvKym Wildmane
5fcKIvAponi Brightmane
51aAIvArch Druid Hamuul Runetotem
6NcAIvTahu Sagewind
8JczIvTurak Runetotem
8hb7IvSheal Runetotem
]],
    [-5001] = [[
F9PtIzHalpa
GFbLI0Etu Ragetotem
HfbkI0Ohanko
H9aCI0Delgo Ragetotem
INYHIzHogor Thunderhoof
I/bdI0Kard Ragetotem
KKVPIzBluffwatcher
LuQ0I0Honor Guard
LzdRI1Sura Wildmane
PHeaI2Aska Mistrunner
PmQNI0Honor Guard
QReDI2Naal Mistrunner
QkSnIzHonor Guard
RlR6I0Cairne Bloodhoof
SFY3IvZangen Stonehoof
TKQGI0Honor Guard
Wxf1I2Sunn Ragetotem
YKT2IzBluffwatcher
YXcVI1Kaga Mistrunner
ZtXzIySewa Mistrunner
azXWIyKah Mistrunner
lNfaIgKomin Winterhoof
mrf6IgNida Winterhoof
pweiIfBluffwatcher
wBD3IvBashana Runetotem
0sdzIdBluffwatcher
1nEcIvCor Grimtotem
1vFcIvMagatha Grimtotem
21ElIvGorm Grimtotem
4HE2IvRahauro
]],
    [-5000] = [[
AKGsIRBluffwatcher
CvFwIRBulrug
DRRpIVAuld Stonespire
D5PaIUEyahn Eagletalon
ETDAIQAtepa
FlCcIQTorn
GxTvIWBrek Stonehoof
GzDFIQChesmu
I9NIIRThrag Stonehoof
JDFHIPHewa
JDF6IPElki
JHTxIWKurm Stonehoof
KDN0ISOrm Stonehoof
KXE3IPAhanu
KtMoIRTaur Stonehoof
LrNNIRKarn Stonehoof
O9KhITFyr Mistrunner
RdL2IXAuctioneer Stampi
R4RQIXBluffwatcher
ULN1IXAuctioneer Gullem
U1DQJBTal
Z/TsIXSage Truthseeker
b/DRIiKuna Thunderhorn
cnGfIiTepa
dBHbIiMahu
dlIzIiFela
dvGqIiVeren Tallstrider
eXG1IiVhan
eZH5IiTagain
fzI7IiGrod
f7JtIiMak
gbGmIhMooranta
hLIaIiRumstag Proudstrider
hZJXIiTarn
hdKbIiUna
hlC0IhNan Mistrunner
l4IUIfBluffwatcher
oFF4IeNata Dawnstrider
ohGYIdMot Dawnstrider
qRF/IdTeg Dawnstrider
vnDrIdKray
v9AlIdTand
wzCuIdMani Winterhoof
xzDwIdBena Winterhoof
1eYwH8Bluffwatcher
4QYIH8Bluffwatcher
8TfDIXPawe Mistrunner
]],
    [-4999] = [[
95HJIXKrendle Bigpockets
]],
    [-4994] = [[
JlYwHqMuuran
KxasHqNarv Hidecrafter
OvZwHrNataka Longhorn
]],
    [-4993] = [[
ZZJvHvTakata Steelblade
frSsHpKireena
gfLjHpMaurin Bonesplitter
hzRaHpHarnor
]],
    [-4990] = [[
gDSYH/Melizza Brimbuzzle
]],
    [-4020] = [[
pddqGmZjolnir
q3dVGmXar'Ti
uLWhGlUn'Thuwa
ubcQGoMishiki
xlY5GkMaster Gadrin
0hY7GjMaster Vornal
1BWeGlUla'elek
13XuGnKali Remik
4bcdGnMiao'zan
4nY2GnVel'rin Fang
53V3GmTai'tasi
7XbBGkHai'zan
9PWoGmK'waii
9XYJGnZansoa
+gQgGjSpirit Healer
/tVbGnTrayexir
]],
    [-4017] = [[
kiHtHZMinor Manifestation of Earth
]],
    [-4015] = [[
D1XgGkJazzik
E5Q2GVLiv Rizzlefix
FfXdGkRanik
G9DDGVGrimble
JnFaGVWharfmaster Dizzywig
JrUgGaVexspindle
KVT7GaGrazlix
KtTMGaBrewmaster Drohn
NPMyGWKilxx
XxR2GYMebok Mizzyrix
X7IxGWCrane Operator Bigglefuzz
aHThGYIronzar
bDOcGaFuzruckle
bfN7GaZikkel
efKEGcSputtervalve
fdIyGcBragok
ttIYGiWrenix's Gizmotronic Apparatus
ttJBGiWrenix the Wretched
txOGGkTinkerwiz
ujOYGqGagsprocket
uxNwGkVazario Linkgrease
vHN6GqGazlowe
7hOlG5Strahad Farsan
8DRIG4Matero Zeshuwal
8TQ5G4Babagaya Shadowcleft
8XQFG5Menara Voidrender
+1OZG7Acolyte Wytula
]],
    [-4014] = [[
TxAfGsMupsi Shacklefridd
]],
    [-4008] = [[
1nBkHxWaldor
3dBGHxEbru
4NCiHxKalldan Felmoon
4zBXHxNalpak
]],
    [-4007] = [[
FlWhHsKiknikle
GzWwHsPizznukle
]],
    [-4005] = [[
H1VXG8Ancestral Spirit
]],
    [-4002] = [[
FRbhIvGhede
]],
    [-4001] = [[
KQWoGkSpirit Healer
]],
    [-4000] = [[
GRaFH6Poshken Hardbinder
GrZ1IYPand Stonebinder
HDfuH2Thurston Xane
HffIH2Father Cobb
H1fwIaXanis Flameweaver
IRbRH4Mertle Murkpen
Q9fjHyMiles Welsh
S1fDHxUrsyn Ghull
]],
    [-3999] = [[
EPAiIAMalakai Cross
GxCzIaSiln Skychaser
HJC0IAApothecary Zamah
KzD5IaBeram Skychaser
KzBvIaTigor Skychaser
OFDOH/Birgitte Cranston
SPC4H/Archmage Shymm
]],
    [-3019] = [[
qJSlGzUkor
]],
    [-3017] = [[
gLPOG3Frang
gQGwG5Spirit Healer
gdOQG2Magga
hJPjG2Jen'shan
ifSbG2Canaga Earthcaller
ivPfG2Zureetha Fargaze
jrRuG2Mai'ah
j/RMG2Ruzan
kBSgG2Shikrik
lpSsG2Ken'jai
nHDvG4Foreman Thazz'ril
nfMTG3Kaltunk
oTeBG7Nartok
o/elG8Hraug
p9UuG5Gornek
szfNG8Kzan Thornslash
s1Z4G5Rwag
uZfKG7Rarc
uleTG8Huklah
ypROG6Duokna
zlQRG6Galgar
z/Q2G6Zlagk
]],
    [-3015] = [[
AFPaG6Acolyte Magaz
]],
    [-3012] = [[
1HNSHsTarban Hearthgrain
6RLOHtGrub
6XLjHtDuhng
]],
    [-3011] = [[
2TR2HwKalyimah Stormcloud
3xR5HwTonga Runetotem
5DR+HwHalija Whitestrider
7pSnHwKil'hala
7zSDHwWrahk
9xV0HwMankrik
]],
    [-3010] = [[
sgFoHsSpirit Healer
]],
    [-3009] = [[
pbFiJkFalla Sagewind
]],
    [-2995] = [[
IDToHrWillow
M1S6HqBibbly F'utzbuckle
]],
    [-2017] = [[
cjeYHCHana'zua
]],
    [-2016] = [[
8hL5I4Telf Joolam
]],
    [-2013] = [[
SnS9JjThun'grim Firegaze
]],
    [-2011] = [[
HZSOHySergra Darkthorn
JRaCIQDarsok Swiftdagger
JtbiH4Thork
PNQdHwMoorane Hearthgrain
StbgHwDevrak
TBWGHwGazrog
U9c4HwHula'mahi
V3cQHwApothecary Helbrim
XxZMHwTari'qa
ZTZYHwBarg
aPVWHwInnkeeper Boorand Plainswind
bFNVHyZargh
bbZ0HwGrenthar
drV0HwLarhka
eFYeHwSikwa
mxe5HwNargal Deatheye
offLHxJahan Hawkwing
q1eHHyTraugh
]],
    [-2010] = [[
erA+HzKorran
oNAbHwUthrok
qBAOHyHraq
]],
    [-2008] = [[
zNJgHwRegthar Deathgate
3ZQ3HsLanti'gah
]],
    [-2004] = [[
8hJIGeSeereth Stonebreak
+RKIGcMakaba Flathoof
]],
    [-2002] = [[
75OvGhWitch Doctor Jin'Zil
]],
    [-1996] = [[
IwZOHwSpirit Healer
]],
    [-1994] = [[
tNc3IcDalinda Malem
]],
    [-1991] = [[
O8aNHtSpirit Healer
lbWpHbAzore Aldamort
]],
    [-1020] = [[
HTDTG5Watch Commander Zalaphil
]],
    [-1002] = [[
Q5UiGZDenni'ka
SzWmGaKen'zigla
UrWmGaDarn Talongrip
]],
    [-1001] = [[
TnC1GZXen'Zilla
]],
    [-19] = [[
2QScGfRazor Hill Grunt
2eaoGhRazor Hill Grunt
8MJIGaSpirit Healer
84PPGaRazor Hill Grunt
90A0GeRazor Hill Grunt
]],
    [-15] = [[
ubeWGrUzzek
]],
    [-7] = [[
oGLlHuSpirit Healer
]],
    [-2] = [[
gbVLGUKaya Flathoof
]],
    [4] = [[
YdbxI0Vahlarriel Demonslayer
fFahIzCaptain Pentigast
fjaFIzCorporal Melkins
o3dII3Kreldig Ungor
ufQNI4Talendria
ytTZI4Maxton Strang
1xbWJVBrother Anton
8xa0JQChristi Galvanis
/xdMJQJanet Hommers
/5cuJQInnkeeper Lyshaerya
]],
    [5] = [[
hDKeJXKeeper Marandis
iDFyJSBaritanas Skyriver
2RAbJOShelgrayn
]],
    [980] = [[
N8YdGiRazor Hill Grunt
]],
    [981] = [[
AEbaGcRazor Hill Grunt
AIEFGbRazor Hill Grunt
AWXkGfRazor Hill Grunt
DDTIGiKaplak
D9apGcTakrin Pathseeker
EVS0GcHarruk
EvTVGiGar'Thok
E1UAGcThotar
H1RYGdOrgnil Soulscar
JvEEGbTai'jin
J8bUGhRazor Hill Grunt
LCLuGaRazor Hill Grunt
LgGDGbRazor Hill Grunt
MbYxGhGrimtak
MxDAGbSwart
N1EhGaTarshaw Jaggedscar
OBY4GgCook Torka
PwGYGbRazor Hill Grunt
QZDMGbJark
SLMhGdFlakk
SlEoGbRawrk
TVTCGfShoja'my
VFWNGhInnkeeper Grosk
WXBFGaKitha
YPDUGbOphek
ZDDQGbDhugru Gorelust
ZjTqGeWuark
ZkJDGdRazor Hill Grunt
ahMhGdGhrawt
bYEmGbRazor Hill Grunt
bzUOGgKrunn
b/LoGdCutac
cOM2GcRazor Hill Grunt
cjRzGdMukdrak
dRSyGgDwukk
eyY0GgRazor Hill Grunt
flS3GgUhgar
f8enHFRazor Hill Grunt
gIBmGeRazor Hill Grunt
juTjGaRazor Hill Grunt
kMPXGbRazor Hill Grunt
oee9HGRazor Hill Grunt
]],
    [982] = [[
EQB5GlRazor Hill Grunt
eIGzHFRazor Hill Grunt
fqDIHcRazor Hill Grunt
f8BKHWRazor Hill Grunt
gLA+HcFurl Scornbrow
hqCEHHRazor Hill Grunt
iIDLHWRazor Hill Grunt
igBGHcRazor Hill Grunt
nMCtHFRazor Hill Grunt
]],
    [985] = [[
AFSQGqAk'Zeloth
L3TOGrKargal Battlescar
]],
    [987] = [[
FQBrHJSpirit Healer
]],
    [1005] = [[
0qXRGdSpirit Healer
]],
    [1980] = [[
YHb+GqRokar Bladeshadow
]],
    [1983] = [[
5nNyGjMisha Tor'kren
]],
    [2001] = [[
2jKcHQGaxim Rustfizzle
4/IGHPKaela Shadowspear
]],
    [2005] = [[
pcJgGjStonetalon Grunt
tsIxGgStonetalon Grunt
]],
    [2982] = [[
59YMGeRezlak
]],
    [2990] = [[
HsCVHsSpirit Healer
WjaiHsWenikee Boltbucket
]],
    [2992] = [[
E3dHHsVrang Wildgore
]],
    [2998] = [[
wvfBGLPiznik
]],
    [3001] = [[
blNpGnZiz Fizziks
l0WjHRSpirit Healer
]],
    [3003] = [[
NPVUIrTsunaman
PzVfIrMor'rogal
fbT/H6Innkeeper Jayka
jxTFIDJeeda
lZRLH5Gereck
mwSCH5Stonetalon Grunt
m2GRH7Stonetalon Grunt
nVVnH6Maggran Earthbinder
qYG2H6Stonetalon Grunt
tTdRH4Braelyn Firehand
1CaRH5Stonetalon Grunt
7ndrH5Grawnal
97UAH4Tammra Windfield
+BbiH5Krond
/odqH6Stonetalon Grunt
]],
    [3004] = [[
l4FkH6Stonetalon Grunt
yBCSH5Tharm
2JAqH6Kulwia
4DA3H6Borand
]],
    [3980] = [[
ThV1GgMargoz
]],
    [3982] = [[
miRoGlSpirit Healer
]],
    [3983] = [[
fRZAHEZelli Hotnozzle
iWaMHEOrgrimmar Grunt
kaXMHEOrgrimmar Grunt
k4WSGmOrgrimmar Grunt
ljY9HEGreeb Ramrocket
/xUaGsRhinag
]],
    [3987] = [[
ItfDHsForeman Grills
VTb/HiWizzlecrank's Shredder
]],
    [3988] = [[
1NJrHsTaskmaster Fizzule
]],
    [3991] = [[
BuaAIMHorde Elite
CjaZINGargok
FFZqILCaptain Shatterskull
FpY9ILKelm Hargunth
GKRaIMHorde Elite
GrX6IMHecht Copperpinch
JkSjIMHorde Elite
3lGVH8Kadrak
]],
    [4001] = [[
z/SWHRVeenix
]],
    [4003] = [[
HrJiI1Hgarth
]],
    [4981] = [[
Mxa0HGFrezza
NMc0GoOrgrimmar Grunt
ShbrHGSnurk Bucksquick
]],
    [4982] = [[
aIfLGrOrgrimmar Grunt
a0cgGrOrgrimmar Grunt
x2ZOGqOrgrimmar Grunt
ycWhGqOrgrimmar Grunt
7iW1GjOrgrimmar Grunt
8JfjGjTrak'gen
8lf7GjShimra
]],
    [4983] = [[
q7R1G8Vehena
rHVhG8Ur'kyo
rTUyHOX'yera
tRVSHOZayus
uvPQG7Uthel'nay
vDQgG7Deino
wHP7G7Enyo
wZQrG7Pephredo
wvQGHLThuul
yrYAG8Arnok
]],
    [4992] = [[
nPX2IWSu'ura Swiftarrow
p/WpIPSentinel Farsong
qbZSIOIlliyana Moonblaze
0JVAH/Gapp Jinglepocket
]],
    [4997] = [[
lRUvHPBraug Dimspirit
]],
    [4998] = [[
ByafGWSpirit Healer
]],
    [5982] = [[
AWcaGhOrgrimmar Grunt
FaeeGROrgrimmar Grunt
IBZRGYOverlord Runthak
KCasGXOrgrimmar Grunt
L9Q1GYOllanus
NRRUGYMorgum
OZRyGYSana
PKbaGaOrgrimmar Grunt
Q2TwGYOrgrimmar Grunt
R/c8GaFrostwolf Ambassador Rokhstrom
T6c/GdOrgrimmar Grunt
Vvd3GcSoran
W1c/GcKarus
YHcQGcKoma
YfVFGgInnkeeper Gryshka
aNUIGgBarkeep Morag
g5SBGkAuctioneer Wabang
iEQ2GkOrgrimmar Grunt
l1R6GkAuctioneer Thathung
mIQrGkOrgrimmar Grunt
nLYfGmKaja
n/TDGkAuctioneer Grimful
oASCGkOrgrimmar Grunt
5reFGAKor'jus
6TPSG+Zamja
7xPoG+Borstan
8xO/G+Xen'to
9LMzGsGotri
]],
    [5983] = [[
EGDaGmOrgrimmar Grunt
HiTvG7Orgrimmar Grunt
HmVmG5Orgrimmar Grunt
J9HaGqUrtrun Clanbringer
K1HMGqGaryl
LBfyG1Ukra'nor
UvFlGTOlvia
VyJCGnOrgrimmar Grunt
YZLCHBRaider Bork
YjAjGVUrtharo
abTTHIStone Guard Zarg
bJTjHIFirst Sergeant Hola'mahi
edT+HILegionnaire Teena
erAZGuCenarion Emissary Blackhoof
f4TbHIHorde Warbringer
hIDiHOOrgrimmar Grunt
hRTZHISergeant Thunderhorn
hjTFHIBlood Guard Zar'shi
iRSwHIDoris Volanthius
iSMwHEOrgrimmar Grunt
idQ6HIBrave Stonehide
inRgHILady Palanseer
jFE0HODoras
kifgG2Orgrimmar Grunt
meJBGwOrgrimmar Grunt
moLLHGOrgrimmar Grunt
oEf5G4Orgrimmar Grunt
tdS/HEZankaja
0PERGyHorthus
1ILeGrOrgrimmar Grunt
1nD4GWKareth
12R5G7Orgrimmar Grunt
3wGQGXOrgrimmar Grunt
4tA3GIBebri Coifcurl
4vG8GYOrmok
6zIcGYShenthul
7LBGGIKor'ghan
7PJAGYTherzok
7wEAGIOrgrimmar Grunt
8pJAGYZando'zan
+HSVG4Shan'ti
]],
    [5984] = [[
Z+f3HDOrgrimmar Grunt
lOXDHEOrgrimmar Grunt
oIUxHEOrgrimmar Grunt
osYIHEOrgrimmar Grunt
r2V6HEOrgrimmar Grunt
9ZMXHFKeldran
]],
    [5991] = [[
8rH3H8Torek
]],
    [5995] = [[
+xGAInKrolg
]],
    [6000] = [[
SFXBH5Nizzik
]],
    [6004] = [[
oACvIlSpirit Healer
]],
    [6981] = [[
VrTeG4Kiro
bqdZGyOrgrimmar Grunt
ejLBG1Jin'sora
oZQBHBBelgrom Rockmaul
qwQoHBOrgrimmar Grunt
svG+HJSorek
uBImHIKarg Skullgore
vBICHIGrezz Ragefist
vJJsHIMagister Savarin
w3GXHJZeggon Botsnap
xVaAGsTharl Stonebleeder
xlJVHISawemba
x0IWHIHorde Warbringer
x1adGrZas'Tysh
y3ZNGrShankys
zfHAHJZel'mak
0JZiGrLumak
1CSBGrOrgrimmar Grunt
1PJTHJSlahtz
6RTYGrGorina
7fTuGrMakaru
9DOsGtNogg
9LPkGtSovik
9nOYGtRoxxik
/ZNxGtRilli Greasygob
//OvGtThund
]],
    [6982] = [[
ALFUGnBorya
ArEaGnRashona Straglash
CLdLF/Neeru Fireblade
ChFzGnTor'phan
DtEVGnMagar
FVFlGnSnang
GQfWGGOrgrimmar Grunt
JUMlGmOrgrimmar Grunt
KrerGBMirket
LVRSHAZilzibin Drumlore
LxRwHAJo'mah
MxR6HAXantili
NDfzGBGrol'dar
NWagGVOrgrimmar Grunt
OBFYGpTamar
OPe8GBZevrost
ORE2GpThuwd
OlfVGBGan'rul Bloodeye
P1E/GpKamari
P9FsGpHandor
RPFzGpKarolek
WiPgGlOrgrimmar Grunt
XiHqGtOrgrimmar Grunt
XmYBGcOrgrimmar Grunt
cNSaHGJandi
cNTiHGZeal'aya
ckFeGyOrgrimmar Grunt
dEYaHAOrgrimmar Grunt
eDVbGpGodan
eVWLGpJhag
flVdGpKithas
gIeQGnOrgrimmar Grunt
g+UBG9Orgrimmar Grunt
iEW8GoOrgrimmar Grunt
iFLWGtMalton Droffers
i9LoGtDran Droffers
nudKGmOrgrimmar Grunt
oQWGGpOrgrimmar Grunt
otRpGqKor'geld
oxSlHHJes'rimon
rPQRGqYelmak
rjSHGqWhuut
]],
    [6983] = [[
AFJEGYGest
ExKIGXRekkul
HNGeGEKatis
H/GLGEMuragus
LNAmGBKurgul
L5BaGBCazul
NpDSGBHagrus
YvDvGnMagenius
Y5DKGnAsoran
biJmGwOrgrimmar Grunt
ccX1G5Eitrigg
cxbuG5Gotura Fourwinds
erPrG6Zor Lonetree
etcgG7Ambassador Dawnsinger
e7WpG5Mokvar
f/chG8Thrall
gPRYG6Searn Firewarder
hRcmG7Apothecary Karlov
jPRlG6Sian'tsu
jbP5G6Kardris Dreamseeker
jhXtG5Vol'jin
kdQJG6Sagorne Creststrider
k7bVG5Master Pyreanor
]],
    [6990] = [[
fFczHsFeran Strongwind
kdb3HtGurda Ragescar
/WUYHoWarsong Scout
]],
    [7978] = [[
2nHYGmJubie Gadgetspring
3fHzGlBlimo Gadgetspring
]],
    [7981] = [[
ANIBGnOkothos Ironrager
AUdVHDOrgrimmar Grunt
AdDGGpSumi
A9IsGoBorgosh Corebender
BDGUGnUg'thok
BXDIGpTumi
BdG4GnOx
BrHQGnShayis Steelfury
B5HvGnKrathok Moltenfist
B7GAGnAturk the Anvil
B9IXGnSnarl
CvDjGpSaru Steelfury
EFJAGnOrokk Omosh
JPeBHLXor'juul
KlE+GoHanashi
KxEsGoSayoc
K5EYGoGrinning Dog
MXE4GoShoma
MXDpGoGalthuk
MpFEGyKoru
MzFpGoZendo'jian
OVEQGoKelgruk Bloodaxe
O1cxHLSian'dur
TmPvHDOrgrimmar Grunt
VXYkG/Xon'cha
V1fpHHXao'tsu
X/PEHDWar-Hunter Molog
Z1aOHCKildar
b1aSHCOgunaro Wolfrunner
]],
    [7982] = [[
NJAIHLOrmak Grimshot
]],
    [7990] = [[
BrT8HoKuray'bin
FzSUHnAdvisor Sunsworn
GTR2HnLocke Okarr
y1HHINFramnali
3/GEH3Ertog Ragetusk
]],
    [7993] = [[
+eHiIHSpirit Healer
]],
    [7995] = [[
DTLGH1Danlaar Nightstride
JnMPH2Jayla
JxKGH2Bhaldaran Ravenshade
KZNjH2Sentinel Velene Starstrike
KvHJH2Cylania Rootstalker
LVF8H2Kylanna
LjP1H2Shandrina
MdGBH2Harklan Moongrove
MpOFH2Caelyb
P1MCH2Ulthaan
]],
    [8976] = [[
RZV/GbCaptain Vanessa Beltis
]],
    [8988] = [[
fGO4IMSpirit Healer
]],
    [8989] = [[
G3eQH3Yama Snowhoof
JdfIH3Innkeeper Kaylisk
NnetH3Vera Nightshade
]],
    [8990] = [[
AbE+H4Vhulgra
BdF2H5Pixel
BpAqH2Senani Thunderheart
CXFSH4Fahrak
F1DkH1Qeeju
KBG5H3Har'alen
L7EnH5Valusha
MtCaH3Burkrum
PnBeH3Mastok Wrilehiss
WZEVH/Loruk Foreststrider
]],
    [8993] = [[
QAKzIpAshenvale Sentinel
YMI4JVAshenvale Sentinel
YsHmIwAshenvale Sentinel
aIK7IpAshenvale Sentinel
]],
    [9002] = [[
PRRHIpHarlown Darkweave
PTS6IpBolyun
RRSrIpAlenndaar Lapidaar
]],
    [9006] = [[
aSccLsCenarion Druid
dGf3MaCenarion Caretaker
]],
    [9007] = [[
J8FqMOCenarion Caretaker
PhAZL9Rynthariel the Keymaster
WnCiMYGatekeeper Kordurus
YMCWL4Cenarion Caretaker
2gJuMAMirkfallon Dryad
20I2L/Cenarion Druid
66Y8LuMirkfallon Keeper
]],
    [9971] = [[
yuOUF8Hydraxian Honor Guard
5mW/GCHydraxian Honor Guard
/QKoF5Hydraxian Honor Guard
]],
    [9984] = [[
e2NgH8Spirit Healer
g1aSH9Brinna Valanaar
ireTH3Loh'atu
nja6H2Jarrodenus
]],
    [9997] = [[
VMQoH8Spirit Healer
]],
    [9998] = [[
bZXVH+Dalria
blRKH/Aayndia Floralwind
cFSjH/Xai'ander
ejHJH9Pelturas Whitemoon
fTG4H+Relara Whitemoon
nbZSH/Haljan Oakheart
sTNWH9Maluressian
v9MfIAMaliynn
wtIwIANantar
wtbeH/Tandaan Lightmane
xVZrIJLardan
xvY/H/Sentinel Thenysil
ylY+H/Vindicator Palanaar
zzMjH/Raene Wolfrunner
0Zb/H/Aeolynn
09NdIAFahran Silentblade
3TJ4IFInnkeeper Kimlya
4XSsH7Faldreas Goeth'Shael
69alH7Shindrell Swiftfire
+hYVH9Llana
]],
    [10001] = [[
WJRBHYLilyn Darkriver
dVRRHWTherysil
]],
    [10002] = [[
t9VaH4Aleanna Edune
]],
    [10004] = [[
rsf8K4Spirit Healer
]],
    [10005] = [[
XPTPJzKeeper Albagorm
dVcdJ7Illyanie
etXTJ6Teloren
m9dHJ9Chylina
qfbRJ+Innkeeper Faralia
]],
    [10007] = [[
CIQ+LsMirkfallon Dryad
]],
    [10971] = [[
D8W+GEHydraxian Honor Guard
IZP2GkDuke Hydraxis
QWWVGBHydraxian Honor Guard
YkKLF7Hydraxian Honor Guard
ZqRpGCHydraxian Honor Guard
]],
    [10976] = [[
bIOIGVSpirit Healer
]],
    [10987] = [[
ecDAIrArtificer
hnCkIrArchitect Nemos
ilOEI5Kayneth Stillwind
l7IjIwSentinel Luciel Starwhisper
mzEWIrPhaedra
nzFFIrVindicator Vedaar
oTIWIwSentinel Melyria Frostshadow
uTArIoIlliyana
uvPJJOSuralais Farwind
]],
    [10988] = [[
hhf5JlAnilia
]],
    [10994] = [[
UHSmJgShael'dryn
]],
    [10998] = [[
DHceH7Daelyshia
]],
    [11001] = [[
dEPlHsSpirit Healer
]],
    [11002] = [[
5dCFGVTeronis' Corpse
]],
    [11975] = [[
GjE1GYLoramus Thalipedes
]],
    [11979] = [[
ObYHIaPeter Galen
]],
    [11980] = [[
hUWSIwSpirit Healer
]],
    [11983] = [[
q3D2IUSentinel Keldara Sunblade
]],
    [12000] = [[
apXkGUFeero Ironhand
cXXrGVDelgren the Purifier
dZV7GVOrendil Broadleaf
vTUuGZSentinel Onaeya
6TP/GgLiladris Moonriver
]],
    [12982] = [[
+/cEH+Kurll
]],
    [12997] = [[
E1JKIwRuul Snowhoof
]],
    [13003] = [[
DbdjGUMuglash
EXevGTKarang Amakkar
HbcZGVWarsong Runner
LbcSGVAndruk
jhJ4GVTalen
]],
    [13004] = [[
AzAPGWMarukai
BVAiGWMitsuwa
GxBJGWJe'neu Sancrea
IjAGGTWik'Tar
MzGcGQKil'Hiwana
]],
    [13981] = [[
QBUKIJSanath Lim-yo
wRemJzNyrill
]],
    [13982] = [[
ERZSIDAg'tor Bloodfist
ExXXIAJediga
HjZgICGruul Darkblade
HtXjIAHaggrum Bloodfist
UBbMIBKroum
]],
    [13993] = [[
1OVQJsSpirit Healer
]],
    [13994] = [[
3LIBJjArathandris Silversky
]],
    [14971] = [[
NrdfHDLord Arkkoroc
]],
    [14978] = [[
PJZnIqOgtinc
]],
    [14981] = [[
Z1KaKkCoral Moongale
jzIHLBRayan Dawnrisen
kHIGLBJoy Ar'nareth
]],
    [14994] = [[
ItfLJsGrazle
jba0KLGorrim
kddHKLGreta Mosshoof
lZcKKOJessir Moonbow
n3dqKOKelek Skykeeper
pLfcKOTaronn Redfeather
phe9KOIvy Leafrunner
qNcIKPEridan Bluewind
]],
    [14995] = [[
atdMKGMaybess Riverbreeze
]],
    [15978] = [[
4QH0IISpirit Healer
]],
    [15983] = [[
nvZYVCEarthcaller Franzahl
]],
    [16000] = [[
y0LIG7Spirit Healer
]],
    [16976] = [[
+9TjI6Kim'jael
]],
    [16983] = [[
auIZUlSpirit Healer
]],
    [16999] = [[
JrXlHnSentinel Aynasha
]],
    [17001] = [[
p7TTGyTherylune
]],
    [17973] = [[
vkIQHqSpirit Healer
]],
    [17982] = [[
1rN8UMVi'el
]],
    [17999] = [[
AHfNHWVolcor
]],
    [18002] = [[
RrLMGiProspector Remtravel
]],
    [18981] = [[
sjCQT2Lorax
]],
    [18998] = [[
jzI+LPCaptured Arko'narin
yLVpL/Brakkar
5PTcL1Bale
55S+L1Altsoba Ragetotem
9ZTmL1Trull Failbane
+AVWL3Bloodvenom Post Brave
+DTFL2Dreka'Sur
/GSNL3Bloodvenom Post Brave
]],
    [19000] = [[
evKAHFTiyani
g9EMHEKerlonian Evershade
hvJGHFUllanna
ihLGHFOnu
]],
    [19997] = [[
UNYfKxRemains of Trey Lightforge
nTIQKdUlathek
]],
    [19998] = [[
BtXWL3Winna Hazzard
KESOL0Bloodvenom Post Brave
M0UKLlBloodvenom Post Brave
PUVyLiBloodvenom Post Brave
]],
    [20997] = [[
H5D7LoImpsy
JfDyLpNiby the Almighty
]],
    [20998] = [[
NTJKKhUr'dan
NrK/KhLord Banehollow
]],
    [21981] = [[
ASMSSaSpirit Healer
VfIoSaRanshalla
]],
    [22001] = [[
XRFvGlSentinel Tysha Moonblade
]],
    [22002] = [[
8LA+GZHeldan Galesong
]],
    [22983] = [[
3bUUTiHaleh
]],
    [22995] = [[
NwJYMPSpirit Healer
]],
    [23990] = [[
+5C6OuDonova Snowden
]],
    [23992] = [[
ATMpPPMylini Frostmoon
BnNRPPMalygen
MNQHPKGolhine the Hooded
NxOHPKNalesette Wildbringer
PBMEPMMishellena
VVQXPDKaerbrus
]],
    [23995] = [[
I1a4MRHastat the Ancient
U1agMLVartrus the Ancient
eTVIMDStoma the Ancient
]],
    [24001] = [[
2HdUGiYalda
48NjGmAuberdine Sentinel
5ULtGmAuberdine Sentinel
//deGYJaelysia
]],
    [24002] = [[
tQFOGgAuberdine Sentinel
xnD4GgGwennyth Bly'Leggonde
xzGNGgCaylais Moonfeather
41ILGQGubber Blump
8dBjGZKyndri
/5CrGZLaird
]],
    [24982] = [[
/PF8ReBronn Fitzwrench
]],
    [24983] = [[
IbGMQrRemorseful Highborne
]],
    [24986] = [[
2cE/Q6Spirit Healer
]],
    [24990] = [[
YwWoPeSpirit Healer
]],
    [25001] = [[
BQb2GYAuberdine Sentinel
F0Q+GcAuberdine Sentinel
G7eJGYBarithras Moonshade
HNfyGZAllyndia
H5QBGnSentinel Elissa Starbreeze
IpNWGeTerenthis
JXRrGcTharnariun Treetender
Jpa/GYSentinel Glynda Nal'Shea
NfV6GeGershala Nightwhisper
aldKGXArchaeologist Hollee
cQa6GXAuberdine Sentinel
eIYyGXAuberdine Sentinel
hnWvGXThelgrum Stonehammer
h9XsGXGorbold Steelhand
idWGGXJenna Lemkenilli
ilXaGXElisa Steelhand
jrWjGYKurdram Stonehammer
kfXBGYDelfrum Flintbeard
nfbHGZAlanndarian Nightsong
oHXVGZValdaron
o5WnGZGrondal Moonbreeze
pPdHGYDalmond
qDW8GZShaldyn
q5cEGYNaram Longclaw
tPdiGYThundris Windweaver
]],
    [25002] = [[
BhA+GoWizbang Cranktoggle
BpAaGZInnkeeper Shaussiy
DyFwGeAuberdine Sentinel
D/CIGZTaldan
GNLDGaCerellean Whiteclaw
UvbNGYFiora Longears
gFAZGZHarlon Thornguard
hnAyGZMavralyn
rcfhGWAuberdine Sentinel
]],
    [25003] = [[
HWFWGWAuberdine Sentinel
XnEOGYThamarian
]],
    [25981] = [[
F5YIRiHimmik
IDYiRiJessica Redpath
IJX9RiGregor Greystone
JzX3RiInnkeeper Vizzie
KZbHRhMalyfous Darkhammer
MXZMRiGogo
MZVfRhFelnok Steelspring
MZWORiLegacki
MjcxRiXizzer Fizzbolt
MpUDRiLunnix Sprocketslip
OjaARiHarlo Wigglesworth
PNSxRiStorm Shadowhoof
QJS4RiWitch Doctor Mau'ari
Q/SiRiUmaron Stragarelm
TXUnRhWixxrak
VNViRhNixxrak
VvVIRhBlixxrak
WTdORiEvie Whirlbrew
YLcFRiUmi Rumplesnicker
YbZbRkZap Farflinger
dBZPRkQia
dFXERkAuctioneer Grizzlin
dTYGRkSeril Scourgebane
eBYHRkLilith the Lithe
erYaRkKilram
fzXARkIzzy Coppergrab
kJPNROMaethrya
nxfvRXYugrek
yUXARNSpirit Healer
]],
    [25982] = [[
UpAeRhAzzleby
]],
    [25991] = [[
pdbrP/Nafien
9HCRPaSalfa
]],
    [26000] = [[
UEZXGnSpirit Healer
XLGEHBAsterion
]],
    [26984] = [[
ofPyR6Natheril Raincaller
tRJrR5Jaron Stoneshaper
tvLKR5Wynd Nightchaser
0pOyR6Syurana
6xLTR6Lyranne Feathersong
]],
    [26985] = [[
uzCfRvGrum Redbeard
]],
    [26991] = [[
cbVCPbMeilosh
drYtPbGorn One Eye
]],
    [27979] = [[
QxelRtUmbranse the Spiritspeaker
S1enRtChal Fairwind
]],
    [27988] = [[
9Of4NhSpirit Healer
]],
    [27989] = [[
v9K2NdGreat Cat Spirit
]],
    [27997] = [[
TrNoGzBalthule Shadowstrike
]],
    [28987] = [[
I3ZnNGClintar Dreamwalker
]],
    [28988] = [[
XZCONNDreamwarden Lurosa
]],
    [28990] = [[
HtIjNfSindrayl
]],
    [28991] = [[
KjWvN8Faustron
]],
    [28997] = [[
brGyGTThe Threshwackonator 4100
]],
    [29982] = [[
9DTURXRilan Howard
+BTBRXSar Browneye
]],
    [29983] = [[
U6fJRKSpirit Healer
]],
    [29989] = [[
dXeNN5Rabine Saturna
mlZaN5Narianna
oFfqN5Meliri
uzbyN3Loganaar
]],
    [29990] = [[
WJQSN3Malvor
aXTkN6Bunthen Plainswind
c1T9N6Silva Fil'naveth
wbIJN5Lorelae Wintersong
0NGUN5Dargon
]],
    [29991] = [[
qFK9NnKeeper Remulos
wjJ+NlTajarri
]],
    [29996] = [[
QJf2GVGelkak Gyromast
]],
    [30984] = [[
g3dMSLRivern Frostwind
]],
    [30989] = [[
CFWMN9Celes Earthborne
K7e1N9Darnall
MVdUN9Geenia Sunshadow
VBRKOdDendrite Starblaze
XpQBOTKharedon
]],
    [30990] = [[
B5R2N+Umber
FNQ8N5Daeolyn Summerleaf
IhS6N5My'lanna
]],
    [30991] = [[
hFCfOBGreat Bear Spirit
]],
    [33003] = [[
vyKNGnDarnassus Sentinel
wJJIGnVesprystus
0ZZMGSAndrol Oakhand
8IclGbDarnassus Sentinel
9hWyGdNessa Shadowsong
/TcIGoDaryn Lightwind
/qXLGdDarnassus Sentinel
]],
    [34003] = [[
A3bnGeErelas Ambersky
BcYfGdSpirit Healer
UMZ6GvDarnassus Sentinel
VEYNGuDarnassus Sentinel
YWXRGvDarnassus Sentinel
Z4anGwDarnassus Sentinel
]],
    [37002] = [[
IvZOZ4Denalan
]],
    [37003] = [[
02XBacSpirit Healer
]],
    [37008] = [[
/tfCbFVinasia
]],
    [37009] = [[
dgZZbHDarnassus Sentinel
diaibbDarnassus Sentinel
g1FobCAnadyia
hna1bESentinel Dalia Sunblade
itFCbCAndrus
jHZ6bELariia
lUWJbbDarnassus Sentinel
n/ezbbPriestess A'moora
ohX9bbGracina Spiritmight
rwWNbbDarnassus Sentinel
tndKbEJandria
uES1bIDarnassus Sentinel
urZlbEElissa Dumas
vpbkbgTyrande Whisperwind
wFcFbgEmissary Valustraa
wIctbgDarnassus Sentinel
wJcPbgRukua
wOaabgDarnassus Sentinel
wVbAbgPriestess Alathea
wxclbgAstarii Starseeker
xjJTbJCyridan
zDa+bHArchmage Mordent Evenshade
3xDtbEMelea
45D/bMCaynrus
5IcibIDarnassus Sentinel
5Ua0bIDarnassus Sentinel
]],
    [37010] = [[
kiAkbbDarnassus Sentinel
qfF9bJChief Archaeologist Greywhisker
rGAubbDarnassus Sentinel
tGEEbIDarnassus Sentinel
]],
    [38001] = [[
dTXHa1Gaerolas Talvethren
]],
    [38002] = [[
wHb/ayZenn Foulhoof
]],
    [38003] = [[
AGW1aeTeldrassil Sentinel
CPXgaeCorithras Moonrage
DfYwaeKal
FxRRagZarrin
GBQ1agNyoma
J9N+aiCyndra Kindwhisper
LTNdaiMalorne Bladeleaf
OlXoatBrannol Eaglemoon
PlV+atJannok Breezesong
Sja0ayInnkeeper Keldamyr
SnTaarKeldas
T9UaasSeriadne
UFaeayMelarith
URWTatSinda
UzYaatSentinel Kyra Starsong
VFUGasDazalar
VFWcatShalomon
V/WkatMeri Ironweave
XfZGatJeena Featherbow
XjXAatKyra Windblade
b5WParOrenthil Whisperwind
cAZqarTeldrassil Sentinel
dAX9arTeldrassil Sentinel
fHZhaqHuntress Nhemai
fHZhaqHuntress Yaeliura
kFX6asSyral Bladeleaf
mMZaayTeldrassil Sentinel
n5YsayAthridas Bearmantle
ojcVayDanlyia
o4bmbbTeldrassil Sentinel
o7dCbANarret Shadowgrove
o/bibAAldia
qpbHbbTallonkai Swiftroot
rvc8ayByancie
sWa5bbTeldrassil Sentinel
sXbLayLaurna Morninglight
]],
    [38005] = [[
DPexaQOben Rageclaw
]],
    [38007] = [[
/AXRbADarnassus Sentinel
]],
    [38008] = [[
AZfHbPEalyshia Dewwhisper
IDTTbTTreshala Fallowbrook
KrbmbELandria
L3cYbMTurian
UdZDbFMythidan
VVZUbPKieran
WLY0bFMerelyssa
XXaXbFGlorandiir
dnTHbAJareth Wildwoods
iBY9bMYldan
iJZqbEEllandrieth
rocpbNDarnassus Sentinel
unTKbAShylenai
vhRybAMydrannul
wLTjbAFyrenna
1FdkbNSildanair
20cFbNDarnassus Sentinel
6ddkbNThyn'tel Bladeweaver
]],
    [38009] = [[
F3PGbGChardryn
HjP3bGFirodren Mooncaller
aPQga0Talaelar
bBRMa0Voloren
bpP8a0Astaia
gPE4a6Auctioneer Golothas
hFDebEAuctioneer Silva'las
jDFwbEAuctioneer Cazarez
kJEta6Auctioneer Tolon
tJDJbDIlyenia Moonfire
txA7bDCylania
vhAkbDMathiel
xFBjbDAriyell Skyshadow
yyY8a2Darnassus Sentinel
0tbMa2Idriana
1ha5a2Garryeth
2Taza2Lairn
9zDSbDArcanist Dulial
93DqbDFima Five-Fingers
/bBAbDLanduen Moonclaw
]],
    [38010] = [[
tRIta1Sarin Starlight
uxJAa1Sister Aquinne
1aG7a2Darnassus Sentinel
]],
    [39002] = [[
5lXkbhPorthannius
]],
    [39006] = [[
l7Q7a9Radnaal Maneweaver
qVSSa+Nadyia Maneweaver
]],
    [39007] = [[
3RN0bFForest Wisp
]],
    [39008] = [[
EOc7bNDarnassus Sentinel
R2IibCSpirit Healer
WTSKbTShalumon
W/S9bTLysheana
XBambFRaedon Duskstriker
YHbabFMe'lynn
YRbCbPSaenorion
YTacbPEladriel
YZaGbPLotherias
ZBSZbTEllaercia
ZFZmbPFaldron
ZhZ3bFElynna
ZlaDbPTelonis
aJbObFTrianna
axaDbPDarianna
gZepbEMythrin'dir
j/WGbBInnkeeper Saelienne
]],
    [39009] = [[
BNBUbDDarnath Bladesinger
CBBnbDArias'ta Bladesinger
ChDfbDElanaria
CqCibDAlliance Brigadier General
TbGDbEDawnwatcher Shaedlass
UZFaa6Ulthir
UjE/bEDawnwatcher Selgorm
U1Eta6Sylvanna Forestmoon
VNGsa6Ainethil
VRGObEArgent Guard Manados
XhGBa6Milla Fairancora
Y7eWafSyurna
ZZcya2Rellian Greenspyre
ZfPFa6Fyldan
aHOba6Alegorn
ardHaWAnishar
jpcGa8Jartsam
kfcpa7Lelanai
lnBzbFVaean
mhBTbPIllianna Moonscribe
m7BIbPFeyden Darkin
obCCbFTaladan
pHBhbFLalina Summermoon
qBK4a8Dannelor
t3bWbPAlassin
vZXGbdSilvaria
whZ4bPJocaste
yxXdbfDorion
zZOabAAncient of Lore
2FavbpJeen'ra Nightrunner
]],
    [39010] = [[
R1BoaTErion Shadewhisper
cxEQbJKyrai
uzCga+Cyroen
vRBPbnArch Druid Fandral Staghelm
wxAfbMMathrengyl Bearwalker
w3C9a+Fylerian Nightwing
xDFpa6Jenal
ylBTa+Denatharion
]],
    [40002] = [[
ldfba4Melithar Staghelm
pzZOa6Dirania Silvershine
]],
    [40003] = [[
ShHua+Conservator Ilthalaine
mqHIa2Spirit Healer
sbM5a3Gilshalan Windwalker
xLDWa7Keina
xhCabJJanna Brightmoon
yvB/bJLyrai
0jBea7Dellylah
2pHeb1Ayanna Everstride
2tEMbTShanda
4BHsb1Mardant Strongoak
7zHVa7Andiss
9RHGa7Khardan Proudblade
9fFZa7Freja Nightwing
/JE6cFTenaron Stormgrip
]],
    [41003] = [[
FxBQbCFrahun Shadewhisper
HpBQbCAlyissia
]],
    [41004] = [[
15BXbTIverron
]],
    [41007] = [[
qRI8a9Sentinel Arynia Cloudsbreak
r/TLbHAlanna Raveneye
]],
    [42008] = [[
BnUHbEMist
]],
    [63063] = [[
wCOcGpSpirit Healer
]],
  },
  [530] = {
    [-21044] = [[
EjLFGWCowlen
]],
    [-21000] = [[
8lcZF2Toranaku
]],
    [-20999] = [[
1vEBF1Ronag the Slave Driver
]],
    [-20998] = [[
ecOjHBMistress of the Mines
smNkG9Dragonmaw Foreman
0seqHCMistress of the Mines
6VLQHjJa'y Nosliw
6XIqHkHorus
9qVKG4Dragonmaw Foreman
]],
    [-20000] = [[
jEUMGBMurkblood Overseer
nuadGFMurkblood Overseer
]],
    [-19999] = [[
1KHUGEMurkblood Overseer
3cTfGKMurkblood Overseer
]],
    [-19998] = [[
ADOGHnGug
AnKOHlYarzill the Merc
BZJjHmTaskmaster Varkule Dragonbreath
DrEmHmChief Overseer Mudlump
FLNOHmDrake Dealer Hurlunk
G/ItHnIllidari Lord Balthas
H3QGHnMurg "Oldie" Muckjaw
IbL2HmRumpus
IxIVHnOverlord Mor'ghor
JnQHHnTrope the Filth-Belcher
LROLHmCaptain Skyshatter
LxQAHmCorlok the Vet
NbQBHmWing Commander Ichman
O7QDHnWing Commander Mulverick
]],
    [-19052] = [[
49eUGBTotem of Yor
]],
    [-19049] = [[
ibToGbBlacksmith Calypso
j1UUGbLogan Daniel
mHTqGcErin Kelly
m3R9Gc"Cookie" McWeaksauce
olPsGcPriestess Kyleen Il'dinare
pHQJGcAdmiral Odesyus
qjPHGcArchaeologist Adamant Ironheart
]],
    [-19044] = [[
UraLGSMagwin
]],
    [-18999] = [[
AyamGKMurkblood Overseer
]],
    [-18053] = [[
olRIHDTolaan
]],
    [-18048] = [[
8XKfGXDraenei Youngling
]],
    [-18046] = [[
eJQeGbTotem of Vark
]],
    [-17997] = [[
QFfyGaAncient Shadowmoon Spirit
]],
    [-17994] = [[
FtQxJAGrand Commander Ruusk
]],
    [-17054] = [[
nPLBHaVindicator Aldar
p3LXHaTechnician Zhanaa
r/MjHbMura
sRMNHbRyosh
0NJAHbKeilnei
1/KhHbKore
4LMGHbFirmanvaar
5lVcHbDraenei Mourner
6KUEHaSpirit Healer
6pKjHbValaatu
+NJ+HbAurelon
]],
    [-17052] = [[
W1XUG1Aeun
]],
    [-17051] = [[
VZI3GSDiktynna
]],
    [-17049] = [[
LyPIGiSpirit Healer
dHDOG+Nabek
flCnG+Kioni
hzHhG9Ziz
jpK+G+Otonambusi
j3AxG+Buruk
lFCMG+Acteon
mPJQG+Anchorite Fateema
nVIEG+Azuremyst Peacekeeper
oNJQG+Daedal
oVKDG9Draenei Artificer
opKkG9Heur
q3ETG8Arugoo of the Stillpine
rBGXG8Dulvi
rlD8G8Totem of Akida
rtEOG8Cryptographer Aurren
uJPwG6Exarch Menelaous
uvA8G9Ruada
vbK/G8Tuluun
wbHnG9Technician Dyvuun
ynBvG9Semid
zZGaG9Esbina
1RJcG9Tullas
3FILG9Guvan
3pJYG8Caregiver Chellan
]],
    [-17047] = [[
PbeQEMTreall
RxfuEyYil
WPcZEsMahri
YDaQEsGornii
ZpcTELVen
kLXcELEllomin
kueIELExodar Peacekeeper
2NfiEHAkham
]],
    [-17046] = [[
QRAkEMGotaan
WBRMECOckil
ZjR6ECFeera
bBIqEAMiall
bZZaESAvelii
cTHsEAArras
ddJkEAMerran
dvbfESKillac
d7Z1ESVord
eVcTESMuhaa
ercTESGanaar
e9J3EBMuaat
gbagESDeremiis
ifSOEtHandiir
kXThEtFingin
lBNcEtKazi
mTP7EsAhonan
opPREsBehomat
0GXlEFExodar Peacekeeper
2LB+EHRemere
3xAxEHHaferet
4ccSEIExodar Peacekeeper
]],
    [-17045] = [[
TTDFGZShalannius
UvEcGZHuntress Kella Nightbow
kLFQEMBaatun
oHGBENJol
o/EYENKavaan
]],
    [-16999] = [[
lxPzIGKarynaku
]],
    [-16998] = [[
3rfSGSMordenai
]],
    [-16996] = [[
0hM6G9Roldemar
2vNYG9Arcanist Thelis
5QExGwSpirit Healer
5VSfHCLelagar
59TTHCAlorya
7/TMHCAlorra
9XM2G8Commander Hobb
+BNKG7Battlemage Vyara
]],
    [-16989] = [[
9XavLpSkyguard Prisoner
]],
    [-16055] = [[
hhTNH1Megelon
]],
    [-16054] = [[
DPIRHbJaeleil
EPGAHbJel
F1IgHbAurok
JJNJHZApprentice Vishael
JvMzHZBotanist Taerix
KNOIHZApprentice Tedon
OJGSHbProenitus
]],
    [-16053] = [[
8NUnHdSpirit of the Vale
]],
    [-16052] = [[
3rXcGXTotem of Tikti
]],
    [-16050] = [[
q9GcHxTotem of Coo
]],
    [-16047] = [[
IobxGZExodar Peacekeeper
IuLDGSExodar Peacekeeper
JtebGZStephanos
LGQIGOExodar Peacekeeper
LOfoGZExodar Peacekeeper
MgJyGSExodar Peacekeeper
Oqb7GZExodar Peacekeeper
YiW6GQExodar Peacekeeper
cMV1GQExodar Peacekeeper
c3NQGQAalun
e9NEGPTorallius the Pack Handler
fsJOGOExodar Peacekeeper
gWK4GPExodar Peacekeeper
]],
    [-16046] = [[
ADDoEERefik
AxRsEFIssca
A5SrEFFunaam
A9DQEENeii
CPE0EFDugiru
JxbeEGBati
KRdkEGMusal
Kha7EFHarnan
LHb5EGOss
L1aUEGEdirah
NNbcEGLunaraa
RHFcD4Fanin
RpFAD4Iressa
SLEiD4Eoch
T6OnEJExodar Peacekeeper
YaWOEJExodar Peacekeeper
b4WaEKExodar Peacekeeper
ckK5EFExodar Peacekeeper
g2TCEFExodar Peacekeeper
hXNYEFNurguni
h4GxEFExodar Peacekeeper
h+cREKExodar Peacekeeper
i2YoEKExodar Peacekeeper
mXPfEGHerald Bran'daan
m3SGEGCuzi
nGVGEGExodar Peacekeeper
odSfEGOnnis
owFEEFExodar Peacekeeper
rDc8D6Ossco
sRc6D6Jaela
tZc5D6Kellag
wnMJBoO'ros
]],
    [-16045] = [[
K5UcEFCemmorhan
MjTiEFAltaa
OvT4EFLucc
ZlNSEWProphet Velen
ajUnEVArcanist Nazalia
fDFIEJFallat
fpEmEJIzmir
f/F4EJCaedmos
haVlEXAlliance Brigadier General
htQTEXLiedel the Just
yxEEEIEgomis
y7EMEIKudrii
zfDJEIThoth
zrYoESGurrag
1TC6EINahogg
1lD7EISessoh
+BQ8ERSixx
]],
    [-15996] = [[
BpP/G9Feranin
DlX2HfVaren the Reclaimer
DzQ8G9Larissa Sunstrike
D9PoG9Arrond
HLM8G7Alieshor
]],
    [-15995] = [[
9DTEG5Spawn of Uvuros
]],
    [-15994] = [[
M5JLHvBorak, Son of Oronok
]],
    [-15992] = [[
AvQUH7Celie Steelwing
AzRkH7Dalin Stouthammer
C7RXH8Dreg Cloudsweeper
IHZ+HvKurdran Wildhammer
O9WHIAEarthmender Sophurus
VDOUH5Ilsa Blusterbrew
VeApHySpirit Healer
WBTCH/Oran Blusterbrew
XNNjH5Brunn Flamebeard
XXOPH5Crinn Pathfinder
cnXZH2Salle Sunforge
cxNiH5Brubeck Stormfoot
epU5H4Gnomus
fTPqH5Eli Thunderstrike
gbTKH2Mari Stonehand
hFTfH2Niobe Whizzlespark
h3S9H2Ordinn Thunderfist
nPTKH2Daggle Ironshaper
oFFeHvGryphonrider Kieran
q9JGHzWarcaller Beersnout
sfAjHvWing Commander Nuainn
]],
    [-15987] = [[
5JQ/KjSahaak
]],
    [-15986] = [[
raNKKvSpirit Healer
]],
    [-15046] = [[
KhPEEmMumman
LVQyEmPhea
M/clEJArred
NPJKEnArthaid
ONcpEJPadaar
OndREJFarii
XbJ/EmCaregiver Breel
ctK9EmMiglik Blotstrom
]],
    [-15045] = [[
A3FIEFSeer Skaltesh
I5PYEoFarseer Nobundo
PhOGEGSulaa
RxAzLMVelaada
SfExEKNus
WbR7EHDekin
fxOgEKErett
jbEVEYBildine
opN8LHSusurrus
rnKZEaHobahken
vAD7EZExodar Peacekeeper
yKGFEZExodar Peacekeeper
]],
    [-14998] = [[
1+MJGbSpirit Healer
]],
    [-14996] = [[
SjF/HKSanoru
X7VTHiUvuros
fXAnHIAkama
]],
    [-14993] = [[
7RN+G/Earthmender Gorboto
79OEG/Earthmender Torlok
]],
    [-14990] = [[
J5FIHqSpirit of Ar'tor
LDEZHuAr'tor, Son of Oronok
]],
    [-14984] = [[
6lJ8GQSkywing
]],
    [-14983] = [[
YVF3GQVindicator Haylen
]],
    [-14981] = [[
7fH0ErSpy Grik'tha
8lHIErField Commander Mahfuun
]],
    [-14979] = [[
VNDvGNOakun
VrEWGNAundro
YVESGNDwarfowitz
Y/EIGNCommander Ra'vaj
ZBFTGNAnchorite Ensham
ZNCUGMChief Archaeologist Letoll
dFBNGNScout Navrin
]],
    [-14978] = [[
nPLHGPKokorek
]],
    [-14049] = [[
jVbuGeMoordo
mNccGeGurf
udQfGjKurz the Revelator
wNQjGkParkat Steelfur
1xfvGmErgh of the Stillpine
19Q0GoStillpine the Younger
5rR8GqHigh Chief Stillpine
]],
    [-14048] = [[
/qX3GtSpirit Healer
]],
    [-14046] = [[
YoPgGYSpirit Healer
]],
    [-13998] = [[
GFPtGUXi'ri
PON3GVSpirit Healer
]],
    [-13993] = [[
YxajHxGryphonrider Nordin
elaDHxStormer Ewan Wildwing
]],
    [-13992] = [[
oreLGyKagrosh
qzebHPParshah
7DG2H2Scout Zagran
]],
    [-13991] = [[
rzCAG1Flanis Swiftwing
]],
    [-13986] = [[
rTD2KmHazzik
r7E1KmSky Commander Adaris
sHFEKmSeverin
tvBuKlSky Sergeant Doryn
x5DaKkGrella
1tI0KtSkyguard Handler Deesak
]],
    [-13982] = [[
FkITF6Spirit Healer
9VL8ErIsfar
]],
    [-13981] = [[
PJJNErProvisioner Tsaalt
PhLHErDealer Tariq
]],
    [-13980] = [[
x1ILExRamdor the Mad
z7MDErHorvon the Armorer
7XIjErGreatfather Aldrimus
8NISErClarissa
8NIiErHa'lei
]],
    [-13051] = [[
KlQfGcTemper
]],
    [-13049] = [[
unBUGOThe Kurken
]],
    [-12998] = [[
yCa7F8Spirit Healer
/HdNGGDunaman
]],
    [-12994] = [[
Z4cBHpEnraged Water Spirit
e+dDHpEnraged Water Spirit
]],
    [-12991] = [[
wBewHOBlood Guard Gulmok
]],
    [-12990] = [[
4REYHPGrutah
6vDPHOGrokom Deatheye
7hCYHOKorthul
91GwHOKrek Cragcrush
]],
    [-12981] = [[
0pMmEs"Slim"
3ZLTErArtificer Morphalius
3tLpEsNexus-Prince Haramad
4XLaErMamdy the "Ologist"
6RJJEs"Captain" Kaftiz
]],
    [-12979] = [[
+rdaGJFloon
]],
    [-12977] = [[
MzN/GNUnkor the Ruthless
iVP+GQKilrath
]],
    [-11998] = [[
CVcvGGMaddix
]],
    [-11997] = [[
IBEBGHHarbinger Saronen
I1MLGGDarmend
MPDOGHCommander Arcus
NDLZGGExarch Onaala
N3LkGGVindicator Aluumen
SbIYGGDearny
U5B5GIAnchorite Ceyla
WHL7GJCaretaker Aluuro
WPCeGINanomah
YbMXGJDorni
]],
    [-11996] = [[
dQdyGWEnraged Water Spirit
fiZ8GWEnraged Water Spirit
lyUYGWEnraged Water Spirit
]],
    [-11995] = [[
c2HUGWEnraged Water Spirit
00WsGWEnraged Water Spirit
4SS+GXEnraged Water Spirit
/YVxGWEnraged Water Spirit
]],
    [-11994] = [[
RicJHbEnraged Water Spirit
j8VLHSEnraged Water Spirit
]],
    [-11991] = [[
IRa4HPSergeant Kargrul
NhfgHfDrek'Gol
S8S1HOSpirit Healer
a9fEIPWarcaller Sardon Truslice
]],
    [-11990] = [[
K/IHHdDama Wildmane
MRHQHdGedrah
MxGoHdOlrokk
SDHcHdJonathan Garrett
WBBYHdResearcher Tiorus
arCKHdChief Apothecary Hildagard
axAQHfInnkeeper Darg Bloodclaw
hLObHuTargrom
lfMQHvEarthmender Splinthoof
o/FeHuKalara
qFG8HuTrop Rendlimb
]],
    [-11985] = [[
N1PbGTLady Dena Kennedy
QBRRGTLieutenant Gravelhammer
QTTcGVCaptain Auric Sunchaser
TBR7GTRos'eleth
TJEKGaFurnan Skysoar
XRYIGUCecil Meyers
ZNL5GUBertelm
dvPHGRThander
hZZXGRLeassian
jXbTGUSpirit Sage Zran
j9KUGTAndarl
knUmGPJenai Starwhisper
krPmGQFabian Lanzonelli
lPNNGRTaela Everstride
ltPqGQLeeli Longhaggle
mhWrGRInnkeeper Biribi
ordOGUSupply Officer Mills
pVXeGQExorcist Sullivan
]],
    [-11981] = [[
03V2F8Lakotae
37WsF9Ethan
47XWF+Siflaed Coldhammer
5BW0F+Morula
5jXLF+Ruogo
6HXlF/Skraa
9NYmGBHigh Priest Orglum
]],
    [-11968] = [[
9pR9E1K'ure
]],
    [-11048] = [[
fnR8GfAonar
kdTkGhVorkhan the Elekk Herder
mdTvGhKessel
oBTdGhLittle Azimi
]],
    [-10996] = [[
BbdNHbOronok Torn-heart
]],
    [-10995] = [[
HwdoGXEnraged Water Spirit
J0ZsGZEnraged Water Spirit
x7LgG+Earthmender Wilda
]],
    [-10994] = [[
AJdYHLGrom'tor, Son of Oronok
]],
    [-10993] = [[
M9XmI4Plexi
]],
    [-10990] = [[
WlTFIKNakansi
]],
    [-10988] = [[
35eqGRTheloria Shadecloak
49e8GRLieutenant Meridian
]],
    [-10983] = [[
i/E9G0Spirit Sage Gartok
jJFjG0Exorcist Vaisha
kDCuG0Malukaz
npMZG0Rungor
onDoG0Tooki
q1MNG0Kurgatok
rvC3G0Dod'ss
sJJLG1Bar Talet
uRE9GzGrek
wjMSG0Innkeeper Grilka
yFDAG0Rakoria
zrIkG0Trag
0VK5G0Rokag
0xLFG0Advisor Faila
/NJWG3Kerna
]],
    [-10981] = [[
IPbTGISoolaveen
8TN8GbScout Neftis
+uEoG2Shadowy Executioner
]],
    [-10979] = [[
MfGxFuAkuno
]],
    [-10976] = [[
/ASCGfCorki
]],
    [-10974] = [[
4LVtGyLump
]],
    [-10972] = [[
NpQjG8Caregiver Isel
WdOSG5Trader Narasu
XPQ2HpFurgu
cRFlGoLuftasia
h3E3GqTelaari Jailor
jtEhGqLakoor
nLCvGoUriku
wnO0GlPoli'lukluk the Wiser
xdNzGlMo'mor the Breaker
yrOtGlOtonbu the Sage
0hXKGoBorto
75WfGaKurenai Pitfighter
8bMxGgNahuud
9zM7GfWarden Moi'bff Jill
]],
    [-10049] = [[
KDeQGePrincess Stillpine
]],
    [-9989] = [[
qvJ8FYDavid Wayne
]],
    [-9986] = [[
FfJkGSShadowstalker Kaide
IhKMGSSergeant Chawni
]],
    [-9985] = [[
GqDeGaSpirit Healer
]],
    [-9983] = [[
ADF5GyMokasa
]],
    [-9982] = [[
H9GpI7Sar'this
V8fCG7Shadowy Executioner
]],
    [-9981] = [[
KgISG5Shadowy Executioner
NMErG3Shadowy Executioner
Q2T8GpShadowy Executioner
TcVdGnShadowy Executioner
UqeMGaShadowy Summoner
U6bGGeShadowy Executioner
VwOIGwShadowy Executioner
XmSOGsShadowy Executioner
YlTIGrShadowy Laborer
ZwDQGyShadowy Executioner
bGK2GzShadowy Summoner
dATEGsShadowy Executioner
fKKJGzShadowy Summoner
gaOTGvShadowy Summoner
g9N+GvShadowy Initiate
ltE7GzShadowmaster Grieve
lwTOGuShadowy Executioner
mpFSGzShadowy Advisor
]],
    [-9979] = [[
6vXNHQAmshesha Stilldark
6xWnHQYurial Soulwater
73YwHQVinemaster Alamaro
]],
    [-9974] = [[
MoTJGnSpirit Healer
]],
    [-9972] = [[
A7KxGfHuntress Bintook
BBJMGfNancila
CPLFGh"Shotgun" Jones
KlJQGgOgir
RDHkGgElementalist Ioki
RzH1GgArechron
R/ITGgSeer Jovar
]],
    [-9971] = [[
H6GAGLConsortium Recruiter
]],
    [-9047] = [[
8DUOHBAstur
9NQ4G+Caregiver Topher Loaal
]],
    [-9045] = [[
1dbsHPGalaen's Corpse
]],
    [-8988] = [[
JtCZGeIsla Starmane
]],
    [-8981] = [[
AlETGRPrivate Weeks
3ofxGVShattrath City Peacekeeper
]],
    [-8980] = [[
lMCjF6Shattrath City Peacekeeper
r1fkHGKirembri Silvermane
r7e0HHHanlir
ypWOFrAaron Hollman
03XlFrMadame Ruby
09aKFtEral
1lVSFrFantei
3DWfFrTobias the Filth Gorger
3pUzFrViggz Shinesparked
4lSQFrNasmara Moonsong
4rSwFrEiin
4tTuFrGriftah
4zb6FrBrendan Turner
49aqFrMuffin Man Moser
5tZsFrNakodu
51RzFrGidge Spellweaver
6ZWKFrGranny Smith
65XKFrJim Saltit
7JYkFrJack Trapper
7LU5FrGrok
7NR0FqAndrion Darkspinner
8VQ7FqCro Threadstrong
8xRFFqDarmari
]],
    [-8979] = [[
EJYpH1Mi'irku Farstep
GXX9HgHigh Enchanter Bardolan
GnYRHgEnchantress Volali
H3ZCHgVoren'thal the Seer
H9VWHTVeynna Dawnstar
IhXhHTFirst Aid
IzX1HTFishing
I/XZHTHerbalism
JHYJHTCooking
JRXuHTMining
JjYCHTSkinning
JnXCHTTailoring
J1X2HTArodis Sunblade
J3XWHTLeatherworking
KFW7HTAlchemy
KJXqHTJewelcrafting
KVXPHTBlacksmithing
KbX+HTInscription
KnXkHTEnchanting
K1X4HTEngineering
MRXHHTLoremaster Skosiris
QiWZIAScryer Arcane Guardian
ZrSJHQMagister Falris
bHFxHCMahir Redstroke
bcTUHQScryer Arcane Guardian
bhFxHCLisrythe Bloodwatch
c4VkHQScryer Arcane Guardian
d/C8HEInnkeeper Haelthol
eNVGHQMagistrix Fyalenn
fzFvHCDathris Sunstriker
hTKMHCNalama the Merchant
hVDgHCIlthuril
iBB7HCTrader Endernor
itOIHCUrumir Stavebright
pdWyHCQuelama Lightblade
rTahHCSelanam the Blade
sxEXHHEnchantress Andiala
tnDuHGScribe Lanloer
weRDHBScryer Arcane Guardian
8gNeHHScryer Arcane Guardian
+qQUHHScryer Arcane Guardian
]],
    [-8978] = [[
0jAHHCBotanist Alaenra
1BAXHCAelthin
]],
    [-8976] = [[
J9JOG8Lantresor of the Blade
]],
    [-8975] = [[
ire6GQEar-Biter
kFd1GRGrikkin Copperspring
]],
    [-8974] = [[
j/BRGT"King" Dond
]],
    [-8971] = [[
+/BGF3Nitrin the Learned
]],
    [-8967] = [[
zHSZGkZerid
2POXGmGezhe
39NhGnJheel
8TWWGnPaulsta'ats
/hLjGoShadrek
]],
    [-8966] = [[
XfOgGgMother Kashur
]],
    [-8048] = [[
5WbIGxDraenei Cartographer
7KZjGwDraenei Cartographer
]],
    [-8047] = [[
GHTQG9Meriaad
HFT/G/Vindicator Aalesia
IcH1GxSpirit Healer
IdbfHGMorae
MVbfHHAchelus
MfQ0HDTracker Lyceon
NdOhHEJessera of Mac'Aree
ORbMHHBeega
OdX4HEKnight-Defender Zunade
P9awHGFazu
SNTsHBStillpine Ambassador Frasaboo
VJSEHBVindicator Aesom
V5SmHBVindicator Boros
WJRvHBVindicator Kuros
aVWoHEInterrogator Elysia
bjO8HAProspector Nachlan
dHVtHDAnchorite Paetheus
dfJZHJLaando
hFdxHRExarch Admetius
hHeLHRHarbinger Mikolaas
l5SCG3Defender Sorli
]],
    [-8046] = [[
m9BpHLDefender Adrielle
]],
    [-7982] = [[
ZNKMGOEarthbinder Tavgren
fDJPGPWarden Treelos
]],
    [-7981] = [[
RwfDGYShattrath City Peacekeeper
UoeeGYShattrath City Peacekeeper
sQOnF5Shattrath City Peacekeeper
]],
    [-7980] = [[
ABWdFpSeymour
CdTLFpErnie Packwell
DbcHGIQuartermaster Enuril
DldPGHScribe Veredis
E5cAGIArcanist Xorith
FNbjGHArcanist Raestan
JvfEGHBerudan Keysworn
L1c+GHL'lura Goldspun
RjScFmMagistrix Aldessia
UQRkFpHorde Warbringer
VvHGFqKixi the Shiv
WDGxFq"Backstab" Bindo Gearbomb
iqe7GEShattrath City Peacekeeper
krDWFpNicole Bartlett
luaMGRShattrath City Peacekeeper
o1e+GEIorioa
twc+GEShattrath City Peacekeeper
yHN3FqKradu Grimblade
zXV3GEYuula
0JM5FqZula Slagfury
2BWSGENutral
+rDkFoNether-Stalker Mah'duun
/7EDFoWind Trader Zhareem
]],
    [-7979] = [[
AMatHFScryer Arcane Guardian
BrXPHHEngineer Sinbei
B1X/HFBarien
FNcmHGIrduil
FTbwHFMiralisse
GHbjHFDaenril
GXaWHFArcher Delvinar
VAK+GRShattrath City Peacekeeper
ayG+GEShattrath City Peacekeeper
ecMcGEShattrath City Peacekeeper
kpCuGSV'eru
pHFgGELady Liadrin
sxM3GESpymistress Mehlisah Highcrown
uFGwGGA'dal
ucQcGEShattrath City Peacekeeper
vDFgGGKhadgar
wfHYGGGeneral Tiras'alan
zhL4GRG'eras
0vLrGEAlmaador
2YTSGRShattrath City Peacekeeper
5eOlGEShattrath City Peacekeeper
9yA+GEShattrath City Peacekeeper
]],
    [-7978] = [[
SAI1IGAldor Vindicator
U4GfIGAldor Vindicator
iPS4IUGarul
j7QsITMinalei
ljD/IRFono
m7D1IPNemiha
naPcISAldor Vindicator
njQNISOruhe
n5RZISTechnician Halmaha
o4R2ISAldor Vindicator
vXDQIPZurii
wtD8IRRecorder Lidio
]],
    [-7977] = [[
S+KOIuShattrath City Peacekeeper
]],
    [-7974] = [[
DjPPGQGarokk
]],
    [-7967] = [[
GEEvGQSpirit Healer
]],
    [-7044] = [[
DtXOHdVindicator Corin
EzW7HeDemolitionist Legoso
IoZ8HdSpirit Healer
ItZOHdScout Jorli
JBZUHdScout Loryi
]],
    [-6982] = [[
B5EnGfBroken Corpse
]],
    [-6981] = [[
BeIAF6Spirit Healer
98fIF7Shattrath City Peacekeeper
]],
    [-6980] = [[
BNYbGELord Torvos
CDYVGEEmissary Mordin
DpAwFsSal'salabim
EhQ1FpJonru
FvEEFrShaarubo
FyQ2FpAlliance Brigadier General
GNB7FrKylene
GpRhFpBattle-Tiger
GpEEFrApprentice Tasserel
GvDxFrLonika Stillblade
HLRgFpOric Coe
HTR2FpMijiri
IfSiFoArcanist Iramhir
LBEqFrRaliq the Drunk
LDFCFrZephyr
MlI+FoWind Trader Lathrai
NJDuFrHaris Pilton
P7DJFrArcanist Savan
llTiFnZoya
lxR0FnSuraku
mLQlFnOnyxien
npPbFnMalfas
qNTEFnVoranaku
qfP3FnJorus
sFSIFnBarthamus
s1YbFoSeth
traFFoThe Rokk
uZVgFpSha'nir
x/R9GCMildred Fletcher
/GX8GYShattrath City Peacekeeper
]],
    [-6979] = [[
BgGgGEShattrath City Peacekeeper
HECiGRShattrath City Peacekeeper
NnfoIQAlchemist Kanhu
OtXqFo"Dirty" Larry
PrQUGGGromden
RzOOGGMendorn
WpRTGHHaldor the Compulsive
WpR2GGVindicator Aeus
XfQEGGScribe Saalyn
XjRCGIQuartermaster Endarin
ebFIFpArcanist Adyria
gvUdGLLorokeem
hxJHFoRilak the Redeemed
iLKaFoDefender Grashna
j9UKGLSkreah
lxVPGXKarokka
oJSEFpAraac
prKgGDLissaf
uhAOFoOloraak
]],
    [-6978] = [[
EJMuIQAdyen the Lightwarden
H9YUImAsuur
J1E7IRVindicator Kaan
KGUzIiAldor Vindicator
KNBJIRTechnician Mihila
LFBdIQOnodo
NbAgIQJijia
OwUAIiAldor Vindicator
OzXxIlIshanah
THL+ITCaylee Dak
TTBrIQKorim
TtBxIQMarksman Bova
UzBVIRWeaver Aoa
VBWSImKelara
VJCZIRDremm
eoFrISAldor Vindicator
iVEFIVHamanar
iYIpISAldor Vindicator
k9EqIVInessera
mFHKIVAhemen
]],
    [-6969] = [[
fKBjFfSpirit Healer
yNKjF6Chief Researcher Kartos
zBKYF6Quartermaster Davian Vaclav
3fHOF6Tasaldan
3fHOF6Banro
+7EfF7Cendrii
]],
    [-6967] = [[
0FOnGSMag'har Captive
]],
    [-6966] = [[
9rKLGzAltruis the Sufferer
]],
    [-6049] = [[
HPCUGVPrince Toreth
]],
    [-6043] = [[
HpPLHRResearcher Cornelius
]],
    [-5991] = [[
wlH9HpLukra
wzGtHpPeon Bolgar
xjGYHpZezzak
yLF4HpAlthen the Historian
yVJvHpApothecary Albreck
y3FnHpEmissary Mordiba
zNLGHpGrelag
zvLsHpHagash the Blind
0ZFBHpOgath the Mad
1hJ2HpMixie Farshot
2LJSHpCaptain Darkhowl
2LF4HpMondul
3RGbHpAmilya Airheart
4PH4HpStone Guard Ambelan
]],
    [-5981] = [[
S3QEGHOld Man Barlo
]],
    [-5980] = [[
AcaEGZShattrath City Peacekeeper
LiK0G2Shattrath City Peacekeeper
]],
    [-5976] = [[
N/avGyPilot Marsha
SiZCG1Hemet Nesingwary
UUaCG1Harold Lane
VRYqG1Shado 'Fitz' Farstrider
]],
    [-5973] = [[
SffFG8Wilda Bearmane
]],
    [-5972] = [[
abOaGqFarseer Margadesh
bTMgGqFarseer Corhuk
fhMpGqFarseer Kurkush
s/FqGyWarden Bullrok
v1IEGyGarrosh
v9HQGyJorin Deadeye
wzGyGyElkay'gan the Mystic
xhImGyCaptain Kroghan
yvIMGyOhlorn Farstrider
yxDoGyOsrok the Immovable
1lVyGzProvisioner Nasela
99JvG3Matron Celestine
+daSG5Karrtog
/VHgG3Matron Qualia
/5awG4Garadar Guard Captain
]],
    [-5970] = [[
CzfSF8Embelar
Dhe6F8Aldraan
D9e4F8Coreiel
]],
    [-5969] = [[
CFCDF+Quartermaster Jaffrey Noreliqe
DBB+F+Chief Researcher Amereldine
]],
    [-5967] = [[
E1BzGMKurenai Captive
9DHfGgElder Ungriz
9jH1GhElder Yorley
+sG8GhSaurfang the Younger
]],
    [-5965] = [[
8CaSJqSpirit Healer
]],
    [-5050] = [[
HPR1GRCaptain Edward Hanes
]],
    [-5045] = [[
PBIwGRClopper Wizbang
]],
    [-5044] = [[
qbQ4FCAqueous
]],
    [-4991] = [[
DeROHOSpirit Healer
]],
    [-4990] = [[
YPE/GvCommander Hogarth
]],
    [-4989] = [[
tzXJGY"Screaming" Screed Luckheed
uBWiGYLegassi
]],
    [-4988] = [[
d/ReHVPrivate Imarion
fzQ5HWScout Makha
]],
    [-4984] = [[
jlWAGeWounded Blood Elf Pilgrim
]],
    [-4979] = [[
nzEKGmCoosh'coosh
]],
    [-4977] = [[
jiBHJNSpirit Healer
]],
    [-4976] = [[
HpLiHFKristen Dipswitch
]],
    [-4973] = [[
B9VfG2Nula the Butcher
F1cBHJGursha
MnfKHJMatron Tikkit
OffXHJGreatmother Geyah
]],
    [-4972] = [[
BVLIG3Vanteg
]],
    [-4971] = [[
KGAOGoConsortium Recruiter
]],
    [-4969] = [[
0oUCFsSpirit Healer
]],
    [-4965] = [[
BZY1JpWatcher Elaira
]],
    [-3990] = [[
0AUkH/Spirit Healer
0HGxIMForce Commander Danath Trollbane
0dIWIMGunny
1pGcIMWarp-Scryer Kryv
2LWeIECaretaker Dilandrus
3NGPIMLieutenant Chadwick
45aPIjJohan Barnes
7rZHIKAlchemist Gribble
75aaIJRorelien
8TYuIJMagus Zabraxis
9nMuH8Lebowski
+jX5IjMichael Schwan
/BYRIjJezebel Bican
]],
    [-3984] = [[
DdZrHUMirren Longbeard
FBaPHUGremni Longbeard
]],
    [-3980] = [[
XBUcGoKayra Longmane
]],
    [-3975] = [[
nIayI/Spirit Healer
]],
    [-3973] = [[
5zEFGwElementalist Untrag
8VDEGwElementalist Lo'ap
8bFIGwElementalist Morgh
+5EEGwElementalist Sharvak
]],
    [-3969] = [[
N4X6EzCorki
]],
    [-3967] = [[
aca/I9Corki
]],
    [-2993] = [[
QvKVHPCorporal Ironridge
RzKcHQSupply Officer Shandria
SBKLHVField Marshal Rohamus
V7H4HTForward Commander Kingston
YZHeHTWing Commander Dabir'ee
]],
    [-2990] = [[
LlXKHuBrumman
MjGdHrHurnak Grimmord
MrF8HrHumphry
NzTyH2Hama
OFTvHvTatiana
OVVyH2Assistant Klatu
OdYSH2Colonel Jules
OzWZHvSid Limbardi
O7V9HvFather Malgor Devidicus
PDTgHvMarkus Scylan
PFXpHvGaston
PNYQH2Anchorite Barada
SjUlHuJelena Nightsky
UhSVHwSergeant Dalton
U3ITHpFei Fei
VPIyHpWarrant Officer Tracy Proudwell
WXFhHnField Commander Romus
WnWCHuHargen Bronzewing
WpU9HuMaster Sergeant Lorin Thalmerok
W/GbHnLogistics Officer Ulrike
XZWoHuGrunda Bronzewing
XrEQHmProspector Murantus
ZjTbHuFlightmaster Krill Bitterhue
]],
    [-2989] = [[
XrEpHBForeman Biggums
qtMAHLHonor Guard Wesilow
rJKZHLDumphry
sHLxHLLieutenant Amadi
]],
    [-2985] = [[
j9fUHsLursa Sunfallow
mjeLHsProvisioner Valine
rtchIfRanger Captain Venn'ren
]],
    [-2984] = [[
RmB5HPSpirit Healer
bjFLHRViera Sunwhisper
cHLaHVAresella
eRKHHVTaleris Dawngazer
eZKtHVPilgrim Gal'ressa
q7BjHrFalconer Drenna Riverwind
q/KLHRMagistrix Carinda
tJJeHSFallesh Sunfallow
t7BAHsInnalia
vpF0HUArcanist Calesthris Dawnstar
wRHhHUApothecary Azethen
xtGOHURyathen the Somber
xxG7HUInnkeeper Bazil Olof'tazun
]],
    [-2982] = [[
B7LZHTNaladu
kxftG6Morod the Windstirrer
4jPyG3Akoru the Firecaller
]],
    [-2981] = [[
7VAeGyAylaan the Waterwaker
]],
    [-2970] = [[
LifiHLGurgthock
L+fhHLWodin the Troll-Servant
]],
    [-1997] = [[
lTe0HGQuartermaster Gorman
v3ZzHGQuartermaster Drake
]],
    [-1996] = [[
vDAcHGAmish Wildhammer
5yD/HGSpirit Healer
9bAmHGCommander Duron
]],
    [-1982] = [[
xTM7GiAmythiel Mistwalker
x5PGGhThiah Redmane
yRPmGhTola'thion
2TNYGsEarthbinder Galandria Nightbreeze
]],
    [-1979] = [[
6DV8GnJuno Dufrain
]],
    [-1972] = [[
djLOHHElder Kuruti
]],
    [-1971] = [[
H5JYJFChalle
]],
    [-1968] = [[
5DN1GkWatcher Leesa'oh
]],
    [-997] = [[
SfdCHGSupply Master Broog
c5awHGDark Cleric Malod
]],
    [-996] = [[
FxAiHGLieutenant General Orion
T5AkHGVlagga Freyfeather
]],
    [-992] = [[
1VQoH9Overlord Hun Maimfist
5/JuIBWing Commander Brack
7DLEICForward Commander To'arch
7TLkICSupply Officer Isabel
]],
    [-986] = [[
7lbbHuFel Orc Corpse
]],
    [-979] = [[
A7PZHTWarden Hamoot
B3IhGpMorthis Whisperwing
FbHWGnWindcaller Blackhoof
IlRoGpKameel Longstride
KHHqGmLauranna Thar'well
KNHLGmIkeyen
KmbMGlSpirit Healer
MnCuGnAshyen
NRMsGnSarinei Whitestar
OROVGmFedryen Swiftspear
SpS4GtLethyn Moonfire
cJTuGvYsiel Windsinger
]],
    [-967] = [[
MrIkGnFahssn
]],
    [8] = [[
JJJPIPApothecary Zelana
]],
    [9] = [[
O/dGHQSergeant Shatterskull
P8c/HQBloodmage
Q7c6HQArcanist Torseldori
]],
    [10] = [[
LRWsHlWind Rider Jahubo
PhT4HlCookie One-Eye
RJVcHlHuntsman Torf Angerhoof
UBUEHmBana Wildmane
gzLOHkBattlecryer Blackeye
hhQOHmMartik Tor'seldori
kXQQHmMegzeg Nukklebust
lJJgHmBarim Spilthoof
lzJKHnMoorutu
mvSzHoZebig
p1ddIBRohok
p6BXHgSpirit Healer
sDWWHoFar Seer Regulkut
s3SCHpQuartermaster Urgronn
s9F4HnKalaen
s9FrHnReagan Mancuso
utOiHpKrugosh
vvGXHnFloyd Pinkus
whFuHnBaxter
zDHNHnDalinna
5BQjHrVurtok Axebreaker
5nRDHqShadow Hunter Ty'jin
6TJCHoBarley
8HQkHqMagister Bloodhawk
8VQHHqStone Guard Stok'ton
8XSJHqCaza'rez
8vRRHqNazgrel
]],
    [11] = [[
3LBlIhKul Inkspiller
4bC7ITApothecary Antonivich
6NDTITRuak Stronghorn
7HB6JEAngela "The Claw" Kestrel
7nDHIhNeferatti
8lCkIhFelannia
]],
    [16] = [[
Wtf9H3Anchorite Obadei
XxYiH2Provisioner Anir
YDfaH2Ikan
YhfEH2Makuru
aZeMH2Talaara
klW8H7Vodesiin
wDG0HaSedai's Corpse
xxRzIKKuma
2renIHElsaana
3tdQIHAmaan the Wise
5RdtIHCaregiver Ophera Windfury
]],
    [17] = [[
e5ESIDBurko
rcBkIISpirit Healer
]],
    [20] = [[
V/LuGnGur'zil
Y/IgGlZurai
chOQGqMagasha
fDKgGnReavij
fPFfGsLorti
]],
    [23] = [[
0nWIIkMunci
/FQ9IUK. Lee Smallfry
/FR2IULoolruna
]],
    [24] = [[
44HCGmSpirit Healer
]],
    [27] = [[
+EVnG0Spirit Healer
]],
    [30] = [[
wbU6GpSeer Janidi
33QkGnDu'ga
5DfvGpMerajit
5FKiGiMack Diver
5bfOG5Shadow Hunter Denjai
9PXNGnMessenger Gazgrigg
]],
    [33] = [[
vfEtGrMsshi'fn
y5MwGmHch'uu
3VQJGpMycah
53D/GiFhwoor
]],
    [1005] = [[
F3aOGBRunetog Wildhammer
JrbQGCGryphoneer Windbellow
NnZiGGSupply Officer Pestle
O1UQGRWing Commander Gryphongar
]],
    [1007] = [[
8fbkIBField Marshal Brock
/TZNH/Gryphoneer Leafbeard
]],
    [1011] = [[
rhI0HEForeman Razelcraz
]],
    [1015] = [[
55EXJSProvisioner Braknar
+JFRJQEarthcaller Ryga
]],
    [1023] = [[
ANS8IUVindicator Idaar
DXXdISJoraal
GHT0ISAnchorite Ahuurn
GJRlISProspector Conall
GlaRIVCaregiver Abidaar
LfRIIURuam
SVWRIbHaalrun
StXUIbNoraani
]],
    [1029] = [[
T8ZTGnSpirit Healer
]],
    [1030] = [[
CpY5GoKhalan
EJVuGoZurjaya
HnZnGrGambarinka
KJRtGpWitch Doctor Tor'gash
QxT+GmCaptured Gnome
]],
    [1033] = [[
AhFlGoGzhun'tt
CtGqGoT'shu
DZE3GqKhn'nix
GDIFGoGshaff
QaVyGnSpirit Healer
]],
    [2007] = [[
IsZAH4Spirit Healer
]],
    [2008] = [[
uGVkKxSpirit Healer
]],
    [2015] = [[
DFF5JOGorkan Bloodfist
]],
    [2021] = [[
z3E8F2Scout Jyoba
]],
    [2026] = [[
2XXzFOWatcher Jhang
7HcXFQMortog Steamhead
]],
    [3009] = [[
a7c4K6Magistrix Seyla
]],
    [3023] = [[
oJKmIJGrunt Grahk
]],
    [3028] = [[
aUOmGnSpirit Healer
w3c8GtHalu
zldYGuTimothy Daniels
ztftGwPuluu
59WXG1Doba
/Na7G0Maktu
]],
    [3029] = [[
3DBuGuMuheru the Weaver
]],
    [4027] = [[
WVXXILSentinel Moonwhisper
]],
    [4028] = [[
ABYzG0Ikuti
IHZXG4Innkeeper Kerp
]],
    [6022] = [[
77cCIxR-3D0
]],
    [7018] = [[
59L1InSky-Master Maxxor
8nKfImRagar
99IbImGrikka
]],
    [7021] = [[
RLTCKmRip Pedalslam
dnViKYBossi Pentapiston
eRSXKcBembil Knockhammer
efXRKXToshley
etZUKYNickwinkle the Metro-Gnome
fPSUKcSassa Weldwell
gFZqKYRally Zapnabber
gZYKKYDizzy Dina
jxY9KYTally Zapnabber
mNUOKbFizit "Doc" Clocktock
3YYUKXSpirit Healer
]],
    [7025] = [[
ATAzGET'chali the Witch Doctor
]],
    [7026] = [[
o+OGI0Spirit Healer
vJcJIxRina Moonspring
3rcIJDCommander Skyshadow
5JRsJATanaide
81WXI+Daranelle
]],
    [8008] = [[
xQW1IZArchmage Vargoth
xxcrHyCustodian Dieworth
yLcIHyLieutenant-Sorcerer Morran
8hbQHuApprentice Andrethan
+3bKHvThadell
]],
    [8010] = [[
vbdPIRCaledis Brightdawn
]],
    [8018] = [[
cjUMItDertrok
fXN5IsErool
hvPcItSilmara
irPNItTaerek
i1YVIsKrugash
nzTKIuLeoroxx
rTVuItSpiritcaller Dohgar
szNvIyMatron Varah
tLRmIvOgrin
uVOoIyBraagor
zLTGIuRuka
]],
    [8021] = [[
AvYYKXSmiles O'Byron
]],
    [8023] = [[
qqQKIYSpirit Healer
3lJmIfRaiza
4PMDIfGarm Wolfbrother
5BLsIfRokgah Bloodgrip
8fVyIfOrgatha
9/RfIfTor'chunk Twoclaws
+hSTIfRexxar
]],
    [8026] = [[
EJOfI/Caoileann
GvdFJFFiskal Shadowsong
Mje/JHInnkeeper Shaunessy
NLRuJACahill
i/RQJHAmerun Leafshade
]],
    [8027] = [[
+EN5L8Spirit Healer
]],
    [8028] = [[
5rUUL/Jho'nass
9JU9L/Ogri'la Merchant
/hU/L/Ogri'la Grubgiver
]],
    [9008] = [[
4BRNH3Bessy
]],
    [9009] = [[
QKCqH6Spirit Healer
]],
    [9010] = [[
GNdgIVCommander Dawnforge
Gnd8IVArcanist Ardonis
etXzIVOverseer Seylanna
]],
    [9019] = [[
CEbfKgSpirit Healer
]],
    [9023] = [[
CROnIfGor'drek
DVXYIfDaga Ramba
D5RpIfNekthar
GFVcIeKarnaze
JhQvIfThrelc
ZDH2IoGholah
b5DeIoFera Palerunner
hfI8IpOld Orok
iXRcIqAgadai
kxQwIrUnoke Tenderhoof
pbK/IrPol Snowhoof
s/GsIsLor
]],
    [9025] = [[
5dHSGNVindicator Vuuleen
]],
    [9028] = [[
BFQjL+Gahk
BHL7L+Mingo
CRNmL9Kronk
C/RDL/Torkus
FLVBL/Ogri'la Keg King
G9JXL+Ogri'la Steelshaper
HzOpL+Chu'a'lor
O9PDL+Ogri'la Trader
VVBcL/Sai'kkal the Elder
v1W3MMSky Sergeant Vanderlip
xxYCMMSky Commander Keller
ypYJMMSkyguard Pyrotechnician
zxW0MNSkyguard Stable Master
2hUiMGAether-tech Apprentice
3NR+MGSkyguard Handler Irena
89UTMGSkyguard Khatie
]],
    [10015] = [[
IzShIUN. D. Meancamp
]],
    [10022] = [[
1LZ3GPChort
4fZdG0Mog'dorg the Wizened
]],
    [11006] = [[
ivewIbSab'aoth
]],
    [11007] = [[
ixBRIbKerpow Blastwrench
nTHDIdHarpax
pCJuIgSpirit Healer
]],
    [11013] = [[
a3fLIRLead Sapper Blastfizzle
]],
    [11014] = [[
cNIzIVKarzo
cxJ2IVZixxy
cxHxIVNandirx
idGjIgKizzie
nhLFIgXyrol
nnLaIfChief Engineer Trep
n3J4IfQiff
oDNrIfLee Sparks
tZS3IgRavandwyr
x0BoIiSpirit Healer
4dJWIfRocket-Chief Fuselage
59OVIfLiza Cutlerflix
7RHjIfPapa Wheeler
9jOuIfInnkeeper Remi Dodoso
93LsIfBlazzle
/PBxIgVeronia
/fLWIfNether-Stalker Khay'ji
/tN5IeExarch Orelis
/xOKIfAnchorite Karja
]],
    [11021] = [[
gjLYIiNoko Moonwhisper
hBI2IkO'Mally Zapnabber
hXKEIiXerintha Ravenoak
j7LKIgWildlord Antelarion
n7PeIgFhyn Leafshadow
pJNbIgTree Warden Chawn
pXNuIgSamia Inkling
qPTLIkCymbre Starsong
sfMMIhTimeon
uBHyIjRashere Pridehoof
ybSaIkMosswood the Ancient
z3QFIiZinyen Swiftstrider
z5HZIjInnkeeper Aelerya
0FQ6IiArthorn Windsong
0LJgIjFaradrella
2pNYIjCommander Haephus Stonewall
3BNZIjLieutenant Fairweather
7gH1IlSpirit Healer
]],
    [11023] = [[
PzLbGX"Lefty" Puddemup
UnLuGSSteamwheedle Sam
ZxInGTBaron Sablemane
]],
    [11027] = [[
7BUSIsKolphis Darkscale
92aNImWyrmcult Acolyte
]],
    [12010] = [[
GDeJIGDrijya
]],
    [12013] = [[
DzJWH5Doctor Vomisa, Ph.T.
]],
    [12014] = [[
AbJDIfGant
AvOaIfSpymaster Thalodien
BbODIfMagistrix Larynna
CJMjIfBoots
DVCGIgKrexcil
EJHvIfKablamm Farflinger
FJM4IfKalynna Lathred
J1K3IfDash
]],
    [12023] = [[
JBecIYWatcher Moonshade
]],
    [12027] = [[
HuS/IwWyrmcult Zealot
JwbPIpWyrmcult Zealot
QiVIIsWyrmcult Acolyte
UIWUI5Wyrmcult Acolyte
VOWVI5Wyrmcult Zealot
XINPIyWyrmcult Provisioner
XYYRI/Wyrmcult Zealot
XcLgIyWyrmcult Provisioner
XmT0IzWyrmcult Zealot
XsNYIyWyrmcult Acolyte
deYRJCWyrmcult Acolyte
hgZjI+Wyrmcult Zealot
hmXdI+Wyrmcult Zealot
jWa6I+Wyrmcult Zealot
qQYnI9Wyrmcult Scout
q8bDI9Wyrmcult Scout
rGQII4Wyrmcult Scout
wGdTI7Wyrmcult Scout
wgVxI8Wyrmcult Scout
]],
    [12028] = [[
dQAFI0Wyrmcult Scout
tWBdI3Wyrmcult Scout
]],
    [13011] = [[
C9IOIgGahruj
FzHvIgDealer Dunar
GzIbIgMama Wheeler
H7JuIgMehrdad
LZJhIgShauly Pore
]],
    [13014] = [[
F3RSIdMaxx A. Million Mk. V
GNRzIeBot-Specialist Alley
]],
    [13016] = [[
PRZAIJNetherologist Coppernickels
]],
    [13018] = [[
cQXzKUSpirit Healer
]],
    [13026] = [[
vyVkIdSpirit Healer
]],
    [14008] = [[
xnPVIdAgent Araxes
]],
    [15005] = [[
rbfIEeShrouded Figure
]],
    [15008] = [[
SZE2IbAgent Ya-six
]],
    [15011] = [[
+nVmL0Audi the Needle
/bbGLhDealer Jadyan
/rZ8LhZarevhi
]],
    [15013] = [[
xDbaIJKaylaan
zdcKIJWind Trader Tuluman
01c9IJNether-Stalker Oazul
]],
    [15015] = [[
LRVoIKForeman Sundown
R1W7JOMagister Theledorn
]],
    [15021] = [[
JEOlKhSpirit Healer
]],
    [15023] = [[
GpLVK0Image of Commander Ameer
]],
    [16005] = [[
NvdEEkTyri
ONchEkJorad Mace
]],
    [16008] = [[
lXQhIaResearcher Navuud
nLOwIaCommander Ameer
qFG1IdCaptain Saeed
qHQhIYFlesh Handler Viridius
s3J1IbProtectorate Nether Drake
tTKjIbProfessor Dabiri
t5XBIMWind Trader Marid
xnWyIMDealer Hazzin
]],
    [16011] = [[
ArT5LzDealer Najeeb
C3OQLzProtectorate Advisor Rahim
ERfQLkEyonix
FHaOLhZuben Elgenubi
F7NyL0Image of Nexus-Prince Haramad
F/aFLhZuben Eschamali
MXeLLhDealer Rashaad
MrbrLjDealer Zijaad
NfeBLhGhabar
OBfdLhDealer Digriz
PbV6LhNether-Stalker Nauthis
QDRqLwGrennik
QFVwLhZephyrion
TXbMLhDealer Aljaan
VVdULhKaraaz
XbZ9LjDealer Malij
XzXKLjJazdalaad
anW3LjDealer Senzik
bRZLLjAsarnan
]],
    [16012] = [[
O9AELhDealer Sadaqat
lfGgJEAurine Moonblaze
]],
    [17012] = [[
C+CtIVSpirit Healer
]],
    [17013] = [[
ICTgJGInactive Fel Reaver
lWE8ItInactive Fel Reaver
qYNcI3Inactive Fel Reaver
]],
    [19011] = [[
MrV/HuTashar
]],
    [23975] = [[
kDEUHgRanger Vedoran
]],
    [24974] = [[
I/CiH9Apprentice Varnis
RrbFHCBlood Knight Dawnstar
]],
    [24975] = [[
8FHDGZApothecary Enith
]],
    [25969] = [[
hVXLIPKiz Coilspanner
]],
    [25970] = [[
URImIOProvisioner Ameenah
V7P1IOMack
hHRgIOKurzel
]],
    [26971] = [[
ZSOFG/Spirit Healer
]],
    [26973] = [[
cXMLG6Apprentice Vor'el
]],
    [27972] = [[
GFIbHJMagister Kaendris
HpJQHTMagister Idonis
H/I6HJMagister Quallestis
IzJbHTArcanist Janeda
]],
    [27975] = [[
I3J6GyApprentice Shatharia
]],
    [28970] = [[
fLCwI4Ranger Vynna
g5BZInHeron Skygaze
h7AiInFarstrider Sedina
ifCEInNarina
lDADI4Apothecary Venustus
mvA8IoFarstrider Dusking
mzBPIoFarstrider Solanna
u5BvIqRanger Krenn'an
vpBEIqCaptain Helios
]],
    [28971] = [[
PDSzHyMagister Sylastor
ePIAIyRanger Lilatha
]],
    [28973] = [[
S7G+HlApothecary Renzithen
V/I3HkEralan
aBNwHjDeathstalker Rathiel
b1EJIATerellia
ePSnHrAdvisor Valwyn
f5SdHrDame Auriferous
gNS4HrHigh Executor Mavren
gNP+HpRanger Lethvalin
gVB1HwInnkeeper Kalarin
g7GyHuProvisioner Vredigar
hHTAHrDeathstalker Maltendis
i7NvHnMagister Darenis
mPDiHvPaniar
mdBzIAMagistrix Aminel
ohD0HvMaster Chef Mouldier
qzQOHnSkymaster Sunwing
sJA4HuBlacksmith Frances
xvITHkQuartermaster Lymel
3BJIHkRathis Tomber
]],
    [29970] = [[
ppBYIkGeranis Whitemorn
/JNTIiRanger Valanna
]],
    [29973] = [[
FKWmHASpirit Healer
]],
    [30971] = [[
AneNIWDying Blood Elf
]],
    [30973] = [[
thBTHWApothecary Thedra
t7BjHXCourier Dawnstrider
]],
    [30975] = [[
VPDjHMKeltus Darkleaf
]],
    [31973] = [[
K5e/HlRunewarden Deryan
]],
    [31975] = [[
3jdYHNLarianna Riverwind
]],
    [32968] = [[
2pc4IoVen'jashi
]],
    [32973] = [[
6rbIHZSathiel
7LOKHuRanger Sareyn
]],
    [32974] = [[
/HCNHZMarniel Amberlight
//CzHZArdeyn Riverwind
]],
    [32975] = [[
sLEHHHElisara Sunstriker
spEPHHLord Saltheril
ywI1HIEversong Partygoer
0ZEKHGMagistrix Eredania
1VEIHGArcanist Sheynathren
4GKFHIEversong Partygoer
4MINHIEversong Partygoer
5vI3HIBotanist Tyniarrel
6FJDHISempstress Ambershine
6SHFHIEversong Partygoer
68EbHIEversong Partygoer
8oIRHIEversong Partygoer
]],
    [33970] = [[
6+dlHjSpirit Healer
7ybRHnSilvermoon Guardian
/4dcHnSilvermoon Guardian
]],
    [33972] = [[
BzA4G8Apprentice Mirveda
]],
    [33973] = [[
AAeJHWSpirit Healer
CUdrHWSilvermoon Guardian
G7f8HXHalis Dawnstrider
M5bvHWVelan Brightoak
]],
    [33974] = [[
AMAYHZSilvermoon Guardian
CdD1HuJilanne
DFEOHhRanger Degolien
DKBrHZSilvermoon Guardian
DlAAHZMagistrix Landra Dawnstrider
]],
    [33975] = [[
kVPOGYVelendris Whitemorn
ljPPGYCaptain Kelisendra
]],
    [34969] = [[
4lNlHyApprentice Loralthalis
]],
    [34970] = [[
C2YKHnSilvermoon Guardian
FNbtHnLieutenant Dawnrunner
F7dkHnPaelarin
HvbLHnZalene Firstlight
KwYcHnSilvermoon Guardian
L+eGHnSilvermoon Guardian
QnbzH3Magister Duskwither
Q4cJHnSilvermoon Guardian
]],
    [34971] = [[
FLBmHpAreyn
GnAnHpArathel Sunforge
]],
    [34973] = [[
TdazGdApprentice Meledor
5NY4GqApprentice Ralen
]],
    [34975] = [[
w9NJGlLey-Keeper Velania
]],
    [34976] = [[
oxXBGxHathvelion Sungaze
]],
    [35970] = [[
G/W+G1Winaestra
NTVMG2Perascamin
]],
    [35971] = [[
I/YKGgInstructor Antheol
TuPOGhSilvermoon Guardian
XQUKGeSilvermoon Guardian
bkRJGbSilvermoon Guardian
wwRSGeSilvermoon City Guardian
wyTNGeSilvermoon City Guardian
+cRYGeSilvermoon City Guardian
+eTBGeSilvermoon City Guardian
/fI0GgKredis
]],
    [35972] = [[
kRDoGZKinamisa
kvELGZMathreyn
k9EqGZSathein
ntZLGiRanger Jaela
oHAYGZSkymistress Gloaming
7RFPGgWinthren
7fEKGgTynna
7nC5GgKeeli
]],
    [35973] = [[
S5cpGnProspector Anvilward
UTcUGnLey-Keeper Caidanis
yaHUGfSpirit Healer
9jHUGsGarridel
+pIeGsPonaris
+7GJGsCeloenus
]],
    [35974] = [[
MuNeGySilvermoon Guardian
avQoG1Silanna
]],
    [36969] = [[
HBIEGgGroundskeeper Wyllithen
]],
    [36970] = [[
H5fIGeLynalis
L7fjGeZaralda
MFe1GeTyn
URViGgAmin
VhXGGgKalinda
WhWOGgGelanthis
becwGeSilvermoon City Guardian
biZcGeSilvermoon City Guardian
xSXWGgSilvermoon City Guardian
yLS2GiCaidori
0tTdGiIthillan
3bS1GiTandron
4YXVGgSilvermoon City Guardian
]],
    [36971] = [[
APT4GeHarassed Citizen
ApJ0GgTandrine
AtTFGeGatewatcher Aendor
FVL7GeSteven Thomas
FhLmGeRoitau
FlMHGeArcanist Myndimendez
GFLyGeMichael Schweitzer
KwdPGgSilvermoon City Guardian
K3ZTGgElana
NTZRGgCeera
PtZSGgHatheon
P4dNGgSilvermoon City Guardian
XbZJGgInnkeeper Jovia
aFWbGrSylann
bFKEGfAlestus
bmAHGeSilvermoon City Guardian
cdW9GrQuelis
g1LOGeOlirea
hxMdGfDrathen
jpXdGfVelanni
nRW5GfZathanna
n9dqGeParnis
weGaGnBlood Knight Adept
w2XKGfSilvermoon City Guardian
0ZHgGcVinemaster Suntouched
1BHjGcInnkeeper Velandra
1wXHGfSilvermoon City Guardian
6pUSGhHarene Plainwalker
]],
    [36972] = [[
ZHNaGjZalle
bLOPGjSathren Azuredawn
nrQ4GfRahein
n1GFGeHerald Amorlin
qdEDGhVynna
rNQTGfFeledis
sDDLGhFeynna
sDMDGeNoraelath
sFE1GhJenath
t3EDGhDarise
vjLMGeWelethelon
2WN6GeSilvermoon City Guardian
6yN4GfSilvermoon City Guardian
]],
    [36973] = [[
AdIRGsVara
BPGmGhInnkeeper Delaniel
B5D/GsKanaria
ClNTGhSleyin
DNEbGiAleinia
D5KLGhAnathos
D8JaGhSilvermoon Guardian
E7G5GiSheri
FtEEGsQuarelestra
GtBVGsLandraelanis
JQI6GhSilvermoon Guardian
KDI+GgSergeant Kan'ren
LBFIGjNoellene
MTMJGhMagister Jaronis
NxDoGjFarsil
OTF7GjHannovia
O1GiGjAeldon Sunbrand
PRFdGjDuelist Larenis
PjEgGqTannaria
PjHmGhTelenus
PnEiGjGeron
UBK3GhKyrenna
]],
    [37970] = [[
JKYCGeSilvermoon City Guardian
JMZmGeSilvermoon City Guardian
JOWfGeSilvermoon City Guardian
UHWyGeDaenice
UJX+GePeriel
ULZKGeNovia
apdOGeMathaleron
cJUhGILord Solanar Bloodwrath
cRVvGfIleda
dlV5GkOsselan
d2WmGMBlood Knight Adept
d4ZlGfSilvermoon City Guardian
enPAGjBipp Glizzitor
evUSGkChampion Bachi
f3MvGlMagistrix Caradess
f7V1GkIthelis
hVUfGIMagister Astalor Bloodsworn
i7dUGeCelana
jbYvGfKnight-Lord Bloodvalor
x7f2GeZandine
]],
    [37971] = [[
BPHMGoZelanis
DpGFGoDarlia
EfHhGoNerisen
GjGlGoElara
JXcIGhRathin
KNeGGhZyandrel
LVPQGfTalionia
Ljc6GhAndra
LxROGfAlamma
PJRSGfZanien
QJP5GeTorian
ReTFGqSilvermoon City Guardian
TNIbGlBelil
UMRFGqSilvermoon City Guardian
UpJKGlZelan
XjLWGqDanwe
YTNaGqYatheon
cYPvGqSilvermoon City Guardian
cfHsGjBemarrin
g8PqGqSilvermoon City Guardian
hlGPGjEriden
sXCpGeShalenn
xBC8GeKieupid
xrDcGeHalthenis
17DKGcTana
17AHGcOninath
4fVoGwLyna
5pXCGwDolothos
5vVvGwZantasia
6pWEGwSedana
7lWMGwLelorian
]],
    [37972] = [[
AnKPGhSorim Lightsong
DfLvGhDeynna
D3I3GhGalana
FZJBGhKeelen Sheets
xPOIHABelestra
xWFpHASilvermoon City Guardian
zyHCHASilvermoon City Guardian
z0EmHASilvermoon City Guardian
0dMDHALotheolan
0pPgHAAldrae
2OGBHASilvermoon City Guardian
]],
    [37974] = [[
jxMWGaSlain Outrunner
]],
    [38971] = [[
DHaNGwMelaris
FVZ0GwBotanist Nathera
Ila2GwCamberon
]],
    [38972] = [[
AXH+HANarinth
BpObG9Lor'themar Theron
CrGTHAInethven
EZJWHAZaedana
GpHZHAQuithas
]],
    [38974] = [[
ABWPGROutrunner Alarion
c5HHGUMaster Kelerun Bloodmourn
]],
    [39974] = [[
YTdkG3Julia Sunstriker
YZfXG3Summoner Teli'Larien
frcDG3Jesthenis Sunstriker
hHcZG3Matron Arena
kJfYG3Pathstalker Kariel
kLeqG3Ranger Sallina
]],
    [39975] = [[
PlVVGrLanthan Perilon
cBFAGyMagistrix Erona
hhBCG3Shara Sunwing
jhCjG2Marsilla Dawnstar
phAeHEWell Watcher Solanian
p7GBG1Raelis Dawnstar
rbDcG0Arcanist Ithanas
sNKbG0Jainthess Thelryn
s7KLG0Arcanist Helion
t7HOG1Faraden Thelryn
30DyG4Spirit Healer
]],
    [48973] = [[
DKQlGfWarden of the Sunwell
D0QFGfHalduron Brightwing
]],
    [49972] = [[
ihYlGjTheremis
jlYuGjArchmage Ne'thul
jrYLGjYrma
0RfeGaAyren Cloudbreaker
]],
    [49973] = [[
KwHpGdSpirit Healer
VZEuGbEldara Dawnrunner
VpFQGbVindicator Xayann
VvEFGbExarch Larethor
WrD1GbCaptain Theris Dawnhearth
1LAIGaOhura
]],
    [50972] = [[
fhPMGXUnrestrained Dragonhawk
]],
  },
  [571] = {
    [-1015] = [[
gFexGTTaruk
pLT9GdScuttle Frostprow
]],
    [-1014] = [[
ArBmGj"Crowleg" Dan
UzAiGSAlanya
bdICGU"Silvermoon" Harry
enEjGTZeh'gehn
ipEMGUHandsome Terry
pDGaGYOlga, the Scalawag Wench
qpFrGgAnnie Bonn
rJFFGZJack Adams
]],
    [-25] = [[
WbOEGPHarry's Bomber
]],
    [-24] = [[
0gY2GXSpirit Healer
]],
    [-19] = [[
Oea3KsSpirit Healer
]],
    [-15] = [[
bYRRGRSpirit Healer
]],
    [976] = [[
27aFLFWalt
37a0LFStanwad
6LabLFEverett McGill
8bYcLKHidalgo the Master Falconer
80YnLLRock Falcon
]],
    [981] = [[
olaTKHOrson Locke
uZcQKGChief Plaguebringer Harris
wncoKHDavid Marks
zjahKHStephan Franks
6BbiKH"Hacksaw" Jenny
]],
    [982] = [[
kHIOKFTobias Sarkhoff
orAOKCPlaguebringer Tillinghast
pDJ8KHTara Cooper
qtKJKHStephen Barone
tVH/KGMary Darrow
t5HKKGBasil Osgood
x/AfKFCormath the Courier
]],
    [1977] = [[
0ECrKvSpirit Healer
]],
    [1978] = [[
orThJ/Ranger Captain Areiel
rTUTJ/Scribe Seguine
]],
    [1980] = [[
FdI+GaByron Welwick
FhOLGbTisha Longbridge
GdMeGbGrumbol Stoutpick
GnOjGbLogistics Officer Brighton
HtMYGbOunhulo
H/PmGbBartleby Armorfist
IRO8GbRosina Rivet
JPMWGbFrederic Burrhus
KvMoGcBernadette Dexter
N3NbGcPricilla Winterwind
OFN0GbEmilune Winterwind
PdVjGiHoratio the Stable Boy
QTVJGiFayin Whisperleaf
RDYLGlSorely Twitchblade
RPYZGkCoot "The Stranger" Albertson
SrVHGsBaron Ulrik von Stromhearth
TBWZGsElizabeth Jackson
TNWqGsBenjamin Clegg
UnX9GiWink Sprinklesprankle
UnB6GVBasil Crowe
VxY+GuMindri Dinkles
VxX+GjInnkeeper Hazel Lagras
V7NwGULord Irulon Trueblade
WDK8GVGuard Captain Zorek
YBYeGiHelen Fairchild
YHYQGiLanolis Dewdrop
ZxZYGjBrom Brewbaster
cTLuGSAnchorite Yazmina
flNWGVThoralius the Wise
gHKuGTRowan Helfgot
hXLCGUTorik
jrHxGSVice Admiral Keller
kHKgGUBeltrand McSorf
n4YBGUSpirit Healer
]],
    [1985] = [[
r9BLKKOrfus of Kamagua
]],
    [1988] = [[
wBRYGNCaregiver Iqniq
2+KnGpSpirit Healer
4DRIGXTrapper Shesh
4fWcGXNoatak
57XZGXAnuniaq
7dQXGXTanaika
7jPZGZArrluk
]],
    [1989] = [[
T7C5GQGrezzix Spindlesnap
UfCoGQLou the Cabin Boy
]],
    [2980] = [[
cnQzFJAres the Oathbound
lLR+GTPulroy the Archaeologist
]],
    [2981] = [[
I/MLEyDaegarn
Y5KYGlScout Valory
tbC+FKGlorenfeld
]],
    [2984] = [[
GzBMJdScout Knowles
]],
    [2988] = [[
Dzf9GVNutaaq
E9W3GWKip Trawlskip
FnVVGXTipvigut
ITPbGXDeniigi
MJPcGYUukkarnit
NHUMGYElder Atuik
]],
    [3975] = [[
erdsKaDonny
]],
    [3979] = [[
x/KVJDLieutenant Icehammer
]],
    [3980] = [[
TeSqGwSpirit Healer
clQeGwDefender Mordun
]],
    [3983] = [[
p6dhImSpirit Healer
]],
    [3984] = [[
aiZuIlEmber Clutch Ancient
]],
    [3985] = [[
AEVLI8Ember Clutch Ancient
]],
    [3986] = [[
3xeWJYLunk-tusk
]],
    [4974] = [[
YxcRGRApothecary Hanes
]],
    [4977] = [[
/9VLKMLongrunner Nanik
]],
    [4981] = [[
T2L1JRSpirit Healer
]],
    [4986] = [[
RzQgJACannoneer Ely
]],
    [4987] = [[
NzWjI8Mage-Lieutenant Malister
P9FBI/Greer Orehammer
QBXKI8Father Levariol
b5JvIxQuartermaster Brevin
dzP1IxJhet Ironbeard
fvbnI2Harrowmeiser
gLQjIyGlen Roberts
krWYI1Bombardier Petrov
kvBDI6Old Man Stonemantle
lfJUI2Finlay Fletcher
mHVSI1Sapper Steelring
nzIsI3Peppy Wrongnozzle
obJAI3Bartender Jason Goodhutch
o9CUI5Explorer Abigail
pbIEI3Innkeeper Celeste Goodhutch
qZCaI5Chelsea Reese
szHMI3Tinky Stabberson
vnFrI3Chef Kettleblack
]],
    [5974] = [[
bxRbGkCaptain Harker
]],
    [5975] = [[
PzZPGYDark Ranger Lyana
]],
    [5976] = [[
tdG6GYDeathstalker Razael
]],
    [5977] = [[
BVX1KKSergeant Gorth
]],
    [5978] = [[
YhffJPLydell
]],
    [6975] = [[
QbfNGnHigh Executor Anselm
QfbEGpPontius
UVWuGdTimothy Holland
U1bzGoRobert Clarke
U3ZMGoAlexandra McQueen
VDXcGzSebastian Crane
XhYcGoPatrick Hall
YBYfGoBarnabas Frye
erb2GpBat Handler Camille
fxb6GpBat Handler Adeline
gPedGnBrock Olson
h/fOGnThomas Kolichio
ihY6GpMagister Varenthas
jdZCGwSally Tompkins
kBZVGpBooker Kells
mbZvGoJonathan Lewis
nJfqGoApothecary Lysander
nLaFGoKristen Smythe
n1aUGoAlexis Walker
o9ZfGoCarter Tiffens
rreGGpWilhelmina Renel
t5ekGpEmil Autumn
6DYFGYAngelina Soren
]],
    [6976] = [[
cNAzGiJamesina Watterly
g6TtGZSpirit Healer
sfAKGpJessica Evans
tXADGpMarjory Kains
txGGHTDrenk Spannerspark
vlBiGoGunter Hansen
vxB1GoRoberta Jacks
]],
    [6978] = [[
CEECJrSpirit Healer
]],
    [6985] = [[
pSTtI8Spirit Healer
]],
    [6987] = [[
onM/IqEngineer Feknut
qhMdIqOverseer Irena Stonemantle
rDOIIqWatcher Moonleaf
rPIpIXSteel Gate Chief Archaeologist
]],
    [6988] = [[
EDaCGUExplorer Jaren
]],
    [7022] = [[
zHbuG0Karuk
]],
    [7023] = [[
0qGQG1Spirit Healer
]],
    [7980] = [[
kxAnJ9Lurielle
]],
    [7981] = [[
wqarJrSpirit Healer
]],
    [7987] = [[
DVLZHILead Archaeologist Malzie
UFFwIpSage Mistwalker
VzE3IpLongrunner Skycloud
]],
    [7988] = [[
OhM5IlLilleth Radescu
StNNIlSamuel Rosemond
UNJhIlApothecary Malthus
U9NGIlApothecary Grick
VXKPIlCelina Summers
]],
    [7989] = [[
rRbyGYOld Icefin
]],
    [8020] = [[
KRXZGkRonald Anderson
OfW/GyGeneral Arlos
OrWsGyCounselor Talbot
QLXfGyHarbinger Vurenn
RVRoGkDarin Goodstitch
RlPjGkBeem Goldsprocket
SNReGkAlestos
SfPRGkSock Brightbolt
VBOzGkFalorn Nightwhisper
VLQ+GkRosemary Bovard
V1OnGkKirea Moondancer
WBQ/GkTrapper Jack
WLWoGgGuard Mitchells
XdQmGkTink Brightbolt
YDOSGkOld Man Robert
Y5QZGkAlexis Marlowe
ZBN9GkRollick MacKreel
Z9W6GgPrivate Brau
r1ZPGbSergeant Hammerhill
shWSGbMark Hanes
u7BKGVNelno Copperbeam
vhOqGnCaptain "Lefty" Lugsail
vlO5GmAdmiral Cantlebree
0HHWGcAirman Skyhopper
17KfGcCelidh Aletracker
2fLdGbMaethor Skyshadow
3pIDGkLeryssa
4PJOGdMagister Dath'omere
4PGeGbTomas Riverwell
5VGnGbMaigra Keenfeather
6LJmGdOld Man Colburn
6PHJGbDurgan Thunderbeak
6lLWGdJames Deacon
9DKgGcMidge
+5OhGbRecruitment Officer Blythe
]],
    [8021] = [[
yNDBGSMedic Hawthorn
]],
    [8979] = [[
dDZfKnBalar Rumsbane
dhY+KnHelga Rumsbane
dnanKlProspector Belvar
d5eBKlLieutenant Maeve
hrYMKlGil Grisert
h5XsKmTrapper Jethan
kpYWKmResearcher Aderan
]],
    [8980] = [[
OzJyKLChristopher Sloan
fFELKhEldrim Mounder
o1LZKsJames Ormsby
pTG6KrArtie Grizzlehand
rXIMKsChristina Daniels
txKfKrForeman Colbey
]],
    [8992] = [[
Wua+GQRocket Propelled Warhead
ZNcEGSBubb Lazarr
]],
    [9020] = [[
BxJdGoVindicator Yaala
DTJRGd"Salty" John Thorpe
IjTcGYArgo Strongstout
KpOuGYBrynna Wilson
KzPXGYLogistics Officer Silverstone
NLRXGYFendrig Redbeard
N3OrGYBroff Bombast
rBMCGwJeremiah Hawning
r2VKGxSpirit Healer
s1L4GuGerald Green
tTLYGvWendy Darren
]],
    [9982] = [[
PtdOKkLongrunner Pembe
SdcjKsNokoma Snowseer
SdfiKlWind Tamer Kagan
WVasKrCelea Frozenmane
bjbeKsMahana Frosthoof
efbIKtBori Wintertotem
]],
    [9983] = [[
b5DqKzAhota Whitefrost
cJFuKzTalu Frosthoof
e5GOKzChieftain Ashtotem
frFUKzGreatmother Ankha
hlF6KzSage Edan
iFDSKyJunat the Wanderer
]],
    [9990] = [[
lveGGlBarblefink
6RGuHAFlamebringer
]],
    [9991] = [[
cPEAGcLieutenant Stuart
cbDpGcBaron Freeman
g1E6GfSergeant Downey
]],
    [9993] = [[
+jSzGgCenturion Kaggrum
/ZTQGgGeneral Khazgar
]],
    [9994] = [[
96Y8GwForgotten Footman
]],
    [9995] = [[
70NuGMForgotten Peasant
+aLaGUForgotten Peasant
/6eUGDForgotten Peasant
]],
    [9996] = [[
zifkGqForgotten Rifleman
40eVGmForgotten Rifleman
+AJ5F+Forgotten Peasant
/0NmGTForgotten Peasant
/4SmGCForgotten Peasant
]],
    [9997] = [[
mCDsGZForgotten Footman
qGHQGgForgotten Footman
]],
    [9998] = [[
6zHkIHEngineer Burke
7RCFIIHigh Abbot Landgren
+VfDIWSenior Scrivener Barriga
]],
    [10003] = [[
YPPeGUKanosak
qPU+GQTua'kea
udRlGWSairuk
udM3GXToalu'u the Mystic
vlRKGWQannik
wHQjGWImnek
wjLRGXKuk'uq
0dKQGUTakubvik
09UdGnEmissary Skyhaven
1vU2GnElder Ko'nani
2zT4GnCaregiver Mumik
2zU9GnEnvoy Ripfang
3VR/GmTrapper Tikaani
4XY+GmMystic Makittuq
6TRSGnCid Flounderfix
6rTGGmTrapper Mau'i
]],
    [10004] = [[
zCCfGoSpirit Healer
]],
    [10018] = [[
59LCGSElder Muahit
5/KsGSHotawa
]],
    [10020] = [[
z/bfGuWilliam Allerton
29O2G2Hierophant Liandra
]],
    [10023] = [[
xdepJhYanni
x0ZdHeWarsong Recruitment Officer
0LfiJhTohfo Skyhoof
0fXIHeQuartermaster Holgoth
3fYEHeShadowstalker Barthus
4PYIHeOverlord Razgor
9bUXHdWarden Nork Bloodfrenzy
]],
    [10024] = [[
zdENHjArmorer Orkuruk
0lAVJhWind Rider Sabamba
1BJ0HjCrog Steelspine
6lCoHlEndorah
7zFeH5Brokkan Bear-Arms
77C3HlAmbassador Talonga
87BUHlWilliamson
9DCsHlFishy Ser'ji
+LHsH5Groll
+VDLH5Nurse Applewood
/XCbH5Arthur Henslowe
]],
    [10026] = [[
zoL5GXHorde Siege Tank
4EKxGYHorde Siege Tank
7uJ5GYHorde Siege Tank
9/LBGaElder Mootoo
+/GTGaWaltor of Pal'ea
]],
    [10987] = [[
SDQ4ILUlfang
]],
    [10988] = [[
dadZHaSpirit Healer
]],
    [10993] = [[
DtKiGiStone Guard Ragetotem
EvL3GjGurtor
]],
    [10994] = [[
FMUwGwForgotten Footman
YEe6GbForgotten Rifleman
]],
    [10995] = [[
AySmGSForgotten Peasant
CAVPGTForgotten Peasant
GIY0GEForgotten Peasant
GUOBGRForgotten Peasant
HIUgGSForgotten Peasant
Iof4GNForgotten Peasant
LISlGSForgotten Peasant
SWSkGQForgotten Peasant
YMTLGTForgotten Peasant
dwLnGXForgotten Peasant
d+AUGdForgotten Rifleman
iQcmGWForgotten Peasant
i6bHGWForgotten Peasant
kEZeGVForgotten Peasant
lSAFGfForgotten Rifleman
lafUGYForgotten Peasant
mIXBGVForgotten Peasant
oSVqGVForgotten Peasant
oiceGYForgotten Peasant
qWZ8GYForgotten Peasant
rYVuGUForgotten Peasant
4EF5GeForgotten Rifleman
7UJKGbForgotten Rifleman
7cC3GbForgotten Peasant
8ORlGlForgotten Rifleman
+CGwGdForgotten Peasant
+UQfGjForgotten Peasant
+gCKGbForgotten Peasant
/mNHGhForgotten Rifleman
]],
    [10996] = [[
CqMhGTForgotten Peasant
C6A0GYForgotten Rifleman
EEHSGFForgotten Peasant
EaPhGTForgotten Peasant
FmXDGhForgotten Rifleman
HeNBGUForgotten Peasant
ImIWGRForgotten Footman
JaOgGQForgotten Peasant
JgBxGAForgotten Peasant
LcUEGgForgotten Rifleman
PaSkGYForgotten Peasant
Tad/GxForgotten Rifleman
W0XUGkForgotten Rifleman
YCc9GxForgotten Rifleman
ekWiGmForgotten Rifleman
gCF/GWForgotten Peasant
ieH/GXForgotten Peasant
jkXgGhForgotten Rifleman
mQfHGoForgotten Rifleman
ncFpGgForgotten Rifleman
nuIhGgForgotten Rifleman
oyLiGiForgotten Rifleman
puBoGfForgotten Rifleman
qgOjGhForgotten Rifleman
syfNGmForgotten Rifleman
y4aAGfForgotten Rifleman
]],
    [10997] = [[
OUBIG2Forgotten Rifleman
lqEJG5Forgotten Rifleman
rGFyG/Forgotten Rifleman
tKIfG9Forgotten Rifleman
tSNKG8Forgotten Footman
]],
    [10998] = [[
CLBhIHAgent Skully
LPIMIIChancellor Amai
O9Q0IBDeathguard Schneider
]],
    [10999] = [[
C5dcGRNishera the Garden Keeper
]],
    [11015] = [[
F3WbGVAgloolik
OHb2GTTupit
S3d6GSTonraq
YhdKGSTarralikitak
ZTZbGSBilko Driftspark
iLRrGSOogrooq
u7ahGqCaregiver Poallu
xJcKGrTrapper Saghani
4SAbGUSpirit Healer
]],
    [11016] = [[
kFDVGuAlornerk
4Wb5GtSpirit Healer
]],
    [11018] = [[
kHH6FvIruk
]],
    [11021] = [[
M9XVHIPrimal Mighthorn
QBYNHIBloodmage Laurith
WFPNHGScout Tungok
]],
    [11023] = [[
DKKNICSpirit Healer
JZcgHkBrunna Ironaxe
]],
    [11024] = [[
AbEIIKNargo Screwbore
AlA4HlOrn Tenderhoof
AxByH5Zend'li Venomtusk
BqDdIKWarsong Recruitment Officer
B5GEH5Adelene Sunlance
CHG5H5Eorain Dawnstrike
ElE5H4Gara Skullcrush
ExEzHlHigh Overlord Saurfang
FPAgH5Tansy Wildmane
FbDrHlMagistrix Kaelana
FlFaHlGarrosh Hellscream
GvDXH5Raenah
H9DXH5Geba'li
JXBVH5Drikka
Otc8HvShadowstalker Ickoris
PLeEHtShadowstalker Canarius
RleMHtFarmer Torp
UBO9HOShadowstalker Luther
V4MzJhWarsong Recruitment Officer
anMjJhTurida Coldwind
]],
    [11025] = [[
Gwf8G0Spirit Healer
]],
    [11026] = [[
A5G+GbGorge the Corpsegrinder
RtJnGxMootoo the Younger
]],
    [11990] = [[
j1HpHFRaider Captain Kronn
7VbqH/Smith Prigka
9BeSH+Sani'i
]],
    [11991] = [[
gJAUH8Provisioner Lorkran
pbEhIEHidetrader Jun'ik
stDhH9Sergeant Thurkin
uHMvIFBarracks Master Rhekku
vZE0ICKragh
wdN3IFMagistrix Phaelista
xvNWIFConqueror Krenna
xuNWIFGorgonna
xzClH9Bookie Vel'jen
ydHJIDCraga Ironsting
yvLWIFSergeant Nazgrim
0TB5H9Grennix Shivwiggle
81BGH+Seer Yagnar
9NBhH+Windseer Grayhorn
]],
    [11992] = [[
HCIEHjSpirit Healer
]],
    [11995] = [[
AYSJGlForgotten Peasant
AgO1GiForgotten Peasant
AoJwGeForgotten Peasant
B+TsGmForgotten Peasant
FsdbGoForgotten Rifleman
G8BuGfForgotten Peasant
IcIFGiForgotten Rifleman
JALnGoForgotten Rifleman
J0OnGtForgotten Rifleman
KaexGtForgotten Rifleman
KgAXGjForgotten Peasant
MgJCGkForgotten Peasant
MqDBGhForgotten Peasant
M6E7GiForgotten Rifleman
PuCPGjForgotten Peasant
Qmf0GwForgotten Footman
RAWPGwForgotten Footman
TSFkGtForgotten Rifleman
]],
    [11996] = [[
DaRSGqForgotten Rifleman
F4M4GvForgotten Rifleman
JkPuGnForgotten Footman
NkMmG0Forgotten Rifleman
PORdGtForgotten Footman
RjZHHBSurveyor Hansen
]],
    [11997] = [[
iJLKI4High Executor Wroth
iVRRIwJosric Fame
iVQzIwQuartermaster Bartlett
ipKtI4Magister Tyr'ganal
jjKfI4Mrs. Winterby
jlLyI4Rohesia Werner
joIVI4Spirit Healer
kUIVI4Lovely Liddia
kfLeI/Spy Mistress Repine
lfJlI3Apothecary Vicky Levine
mrE4I4Chief Plaguebringer Middleton
nNK/I4Garmin Herzog
qTDyI4Junior Apothecary Lawrence
sNNNI3Junter Weiss
srKnI3Apothecary Rose
tNKbI4Apothecary Wormwick
tPJ9I3Bradley Towns
t9IeI3Harold Haggler
vPREI2Hansel Bauer
zGEDI5Forsaken Blight Spreader
14C4I5Forsaken Blight Spreader
48B2I7Forsaken Blight Spreader
]],
    [12003] = [[
u0YaISSnowfall Glade Pup
]],
    [12005] = [[
AnLMISMage-Commander Evenstar
]],
    [12008] = [[
ycXmG2Dead Mage Hunter
1qbUGuDead Mage Hunter
]],
    [12009] = [[
2cBZGuDead Mage Hunter
]],
    [12014] = [[
KjfRGnPrivate Casey
3+MVGxThassarian
]],
    [12015] = [[
KdAaGnCorporal Venn
]],
    [12019] = [[
NLDoGSAtaika
RLCjGTUtaik
2gbWGgFizzcrank Recon Pilot
]],
    [12020] = [[
enUQHAArch Druid Lathorius
g3SRHAHierophant Cenius
hTWGHAZaza
/YGMGdFizzcrank Recon Pilot
]],
    [12025] = [[
KXWGHxShadowstalker Getry
]],
    [12981] = [[
BHeMJ4Kodian
]],
    [12985] = [[
f9Z+KFOrsonn
]],
    [12988] = [[
adfxJZMatthew Ackerman
ziXvJdSpirit Healer
8nRCJ8Ivan
]],
    [12989] = [[
SfDLJjYolanda Haymer
SfDHJaBenjamin Jacobs
TvDaJaJennifer Bell
UrB2JjSaffron Reynolds
UtESJaLieutenant Dumont
WJHoJXLisa Philbrook
WdCiJaMaster Woodsman Anderhol
WrAdJZWoodsman Drake
XVHTJXBrom Armstrong
XlF9JZJesse Masters
YDDKJaMagistrix Haelenai
YFQ4HiScout Captain Carter
azItJXHierophant Thayreen
d9HvJXVana Grey
]],
    [12992] = [[
OieUIDImage of Drakuru
]],
    [12994] = [[
Wef5IOSpirit Healer
]],
    [12995] = [[
YTCQIOOrik Trueheart
ZJByIOTilda Darathan
yjXUHiPlunderbeard
]],
    [13000] = [[
w3elG/Trizormu
w4ekITWyrmrest Defender
ykXWIMWyrmrest Defender
9RfUG/Ferithos
+AfKITWyrmrest Defender
+9WeHERisera
/sX8ILWyrmrest Defender
]],
    [13001] = [[
tgMUIKWyrmrest Defender
tvAmG/Aurastrasza
t6BtITWyrmrest Defender
uvAwG/Lauriel Trueblade
v+E4ITWyrmrest Defender
wBFEG/Dalormi
yXCOLnKrasus
yxB7LnAlexstrasza the Life-Binder
0KAvLnChromie
05DsLnLord Itharius
17GEIFLord Afrasastrasz
2fD6LnKalecgos
2rCIG+Demestrasz
2sCHG+Spirit Healer
3FAQLnNalice
3VPaHETariolstrasz
7cMwIMWyrmrest Defender
8fFiG/Lethecus
8kFxIUWyrmrest Defender
/NEMLlTorastrasza
/WClIUWyrmrest Defender
]],
    [13004] = [[
IqRgIcSnowfall Glade Pup
LUCMIeSnowfall Glade Pup
]],
    [13007] = [[
b3cAHWSarendryana
kjYIHRDoldaen
klbTHSCourier Lanson
k5XaHRSaramer Whitewillow
lZa1HRNaohain
mDXcHRLanus Longleaf
mVbAHRSentinel Sweetspring
nLbcHRModoru
pfY0HRWarden Jodi Moonsong
rTaEHSImage of Archmage Modera
rnZxHRCommander Saia Azuresteel
shYzHRPalena Silvercloud
urZ5HRSentinel Amberline
]],
    [13008] = [[
ADbzGxEthenial Moonshadow
AKe2GzDead Mage Hunter
NWQQG7Dead Mage Hunter
PMThG1Dead Mage Hunter
TIMkG9Dead Mage Hunter
sAGrHWSpirit Healer
1udJHEDead Mage Hunter
]],
    [13009] = [[
ByEMGvDead Mage Hunter
LiE8GzDead Mage Hunter
X+HSG2Dead Mage Hunter
b4EQGzDead Mage Hunter
pELQHKDead Mage Hunter
p2Q+HPDead Mage Hunter
zKK/HRDead Mage Hunter
24FlHLDead Mage Hunter
]],
    [13015] = [[
bPa8GjMother Tauranook
dhfDGhOmu Spiritbreeze
98e6GmSpirit Healer
]],
    [13016] = [[
WxCtGhSage Earth and Sky
ZjFOGhTrader Alorn
cfGVGhSnow Tracker Junek
dDECGgGreatfather Mahan
e9FGGfIron Eyes
f9KWGhTiponi Stormwhisper
ghHSGhDanook Stormwhisper
hlMBGiSage Aeire
inMfGiChieftain Wintergale
ixESGgHalona Stormwhisper
jLJ4GhPahu Frosthoof
jNHSGhTewah Chillmane
jVL+GiDurm Icehide
lTA/GiFezzix Geartwist
lZACGiDorain Frosthoof
ljKNGhAwan Iceborn
mLCUGiGreatmother Taiga
wvOxGdWind Tamer Barah
]],
    [13018] = [[
kibHGdFizzcrank Recon Pilot
]],
    [13019] = [[
HMWiGdFizzcrank Recon Pilot
WmanGeFizzcrank Recon Pilot
qya9GeFizzcrank Recon Pilot
wZBmGgCrashed Recon Pilot
wlS8GPIggy "Tailspin" Cogtoggle
]],
    [13020] = [[
QoC/GdFizzcrank Recon Pilot
YWH2GiFizzcrank Recon Pilot
pcELGhFizzcrank Recon Pilot
xeAiGdFizzcrank Recon Pilot
]],
    [13021] = [[
tpIHHHEtaruk
]],
    [13022] = [[
40X2IRSpirit Healer
]],
    [13023] = [[
h/BKIiWarmage Anzim
8xIsIYSurristrasz
]],
    [13025] = [[
8nfTJTRaelorasz
+HeDJTLibrarian Serrah
]],
    [13026] = [[
9fAoJTWarmage Adami
95B9JTArchmage Berinand
]],
    [13979] = [[
5hbVIHRaegar Breakbrow
7RcDIHMountaineer Kilian
]],
    [13982] = [[
/BIPJhLitoko Icetotem
]],
    [13986] = [[
/NUTK1Ruuna the Blind
]],
    [13988] = [[
BnPpJ0Aspen Grove Trader
CBR6J0Aspen Grove Supplier
]],
    [13992] = [[
8pHzJgMack Fearsen
87JwJgBudd
]],
    [13994] = [[
60P7IgAlliance Steam Tank
]],
    [13995] = [[
UOdnITSpirit Healer
UtLeH2Yord "Calamity" Icebeard
WNK5H2Ambo Cash
]],
    [13996] = [[
AVbJJDCavalier Durkon
YNMVHdLegion Commander Yorik
vTeDJUCommander Lynore Windstryke
4zaiJWZelig the Visionary
]],
    [13997] = [[
MJGdJsDrolfy
NdG8JmTrixy Trixerton
OlG8JyFanny McLumpkins
RnFmJnLexey Brevig
VTHBJmZybarus of Darnassus
XfD2JmMaster Smith Devin Brevig
bJD+JlHighlord Leoric Von Zeldig
blDpJmSiege Engineer Quarterflash
dNI4JoGryphon Commander Urik
gHJJJnRodney Wells
1fLUJmInquisitor Hallard
1gK7JvCommander Eligor Dawnbringer
1zKcJmMayor Godfrey
]],
    [14000] = [[
P1egHENethestrasz
]],
    [14001] = [[
CDBILlCielstrasza
]],
    [14002] = [[
d/XYHpCeristrasz
]],
    [14004] = [[
V/YHIfVargastrasz
]],
    [14005] = [[
8TfvHqMessenger Torvus
//YqIZOrphan Matron Twinbreeze
]],
    [14006] = [[
oxIbHnDoctor Sintar Malefious
pRHlHnApothecary Bressa
r3BdHnSoar Hawkfury
tXKVHoCaptain Gort
yNFZHqEarthwarden Grife
4lExHpBorus Ironbender
5vGKHnAegalas
6jHSHnAfha
65KWHqGreatmother Icemist
79HlHnZebu'tan
9HEvHnQuartermaster Gakzug
+VEsHnSenior Sergeant Juktok
+9HoHnAlys Vol'tyr
]],
    [14008] = [[
W9N1GzKilix the Unraveler
3mCSHuSpirit Healer
]],
    [14011] = [[
CqEfHWSpirit Healer
OXMAHoWartook Iceborn
fMGGHrTaunka'le Refugee
f6J0HtTaunka'le Refugee
f9BxHpBlood Guard Roh'kill
iyKvHtTaunka'le Refugee
jEB0HqTaunka'le Refugee
nuCRHrTaunka'le Refugee
ogH2HtTaunka'le Refugee
osNUHrTaunka'le Refugee
pCRvHtTaunka'le Refugee
qqGrHtTaunka'le Refugee
rsMjHrTaunka'le Refugee
tGOhHrTaunka'le Refugee
vQC8HrTaunka'le Refugee
v0TPHtTaunka'le Refugee
zAOpHrTaunka'le Refugee
zOFlHrTaunka'le Refugee
zYCKHrTaunka'le Refugee
]],
    [14013] = [[
a+fDNpThassarian
]],
    [14019] = [[
BwVXGfFizzcrank Recon Pilot
GeYdGdFizzcrank Recon Pilot
VeYgGdFizzcrank Recon Pilot
iOPiGUFizzcrank Recon Pilot
mAV6GPFizzcrank Recon Pilot
]],
    [14020] = [[
kpC6GpKhu'nok the Behemoth
]],
    [14022] = [[
KRf6I2Librarian Ingram
MJegI2Apprentice Rosen
NzffIcApprentice Fraser
QfeqI2Librarian Erickson
]],
    [14023] = [[
CxI4IYLibrarian Hamilton
HtLQIYLibrarian Garren
H/JLIYLibrarian Donathan
M3BhInLibrarian Normantis
M3B+I2Librarian Jeffers
OvBMI/Initiate Mehrtens
PlAHIcLibrarian Whitley
RLBOI/Archmage Evanor
RLBbI2Librarian Andersen
]],
    [14025] = [[
A7fkJULibrarian Tiare
]],
    [14026] = [[
IqSsI8Spirit Healer
]],
    [14982] = [[
ALKlJjSoulok Stormfury
A3HNJiChaska Frosthoof
BTJUJiSage Paluna
CDJiJhScout Vor'takh
DdI7JhTormak the Scarred
FvJ9JiProspector Rokar
IjK5JpMakki Wintergale
I1NVJmSanut Swiftspear
I3H4JhAiyan Coldwind
KfLtJpKoro the Wanderer
nTL8JWAnya
]],
    [14983] = [[
6IbsJkSasha
]],
    [14987] = [[
jTS2KnSergeant Hartsman
l9RtKpSynipus
npREKqPipthwack
t9LmKpRheanna
]],
    [14990] = [[
f0eaJmSpirit Healer
]],
    [14992] = [[
BBMeJhAmeenah
BJJXJhDrakuru
CnK8JhSamir
KnN8JhPrigmon
]],
    [14994] = [[
ATQtIgDuke August Foehammer
GOP8IgAlliance Steam Tank
HEVdIgAlliance Steam Tank
JsRMIgAlliance Steam Tank
JyUVIgAlliance Steam Tank
]],
    [14996] = [[
J5cMJtVas the Unstable
nLJ3H6Slinkin the Demo-gnome
]],
    [15005] = [[
AnZ0HsOverlord Agmar
AmS8HrSpirit Healer
BtanHtImage of Archmage Aethas Sunreaver
F7eYHqNarzun Skybreaker
]],
    [15006] = [[
BXElHnSiegesmith Gulda
BfFgHnTradesman Kontor
GZAgHqValnok Windrager
I6HPHrRoanauk Icemist
]],
    [15009] = [[
rpG9IPBanthok Icemist
]],
    [15011] = [[
AsKpHrTaunka'le Refugee
DyGlHrTaunka'le Refugee
H8KNHqTaunka'le Refugee
]],
    [15013] = [[
/RU4IUHigh Priest Andorath
]],
    [15016] = [[
lFVUGqSage Highmesa
]],
    [15021] = [[
m4KzGvWooly Mammoth Bull
]],
    [15022] = [[
FCRxHVDead Caravan Guard
I4LaHTDead Caravan Guard
PKHQHNDead Caravan Worker
SEC/HGDead Caravan Worker
X6TLHYDead Caravan Worker
ZSGxHNDead Caravan Guard
aQNEHQDead Caravan Guard
aYDfHFDead Caravan Worker
fcEUHFDead Caravan Guard
gmJIHLDead Caravan Guard
jQQPHXDead Caravan Guard
lSLmHPDead Caravan Guard
l4FCHGDead Caravan Guard
oMBbHCDead Caravan Worker
pyIVHKDead Caravan Guard
saOFHQDead Caravan Guard
s+ShHZDead Caravan Guard
tcY2HbDead Caravan Guard
twKMHMDead Caravan Worker
weQaHVDead Caravan Guard
yUU2HcDead Caravan Guard
yYGiHBDead Caravan Worker
0uRuHYDead Caravan Guard
3qOxHRDead Caravan Guard
3wUSHZDead Caravan Guard
4gbZHZDead Caravan Worker
6WKQHKDead Caravan Guard
6oRnHUDead Caravan Worker
8AWIHYDead Caravan Worker
]],
    [15024] = [[
pPerGuGlrglrglr
rNfhGtLurgglbr
]],
    [15026] = [[
aHa3OfCorastrasza
]],
    [15979] = [[
9JJwGSGavrock
]],
    [15980] = [[
4lQKGkKraz
45PcGkDatalore Smallsphere
5jRGGkHarkor
]],
    [15981] = [[
ERPtH1Hugh Glass
]],
    [15985] = [[
4vSTKYEmily
42dJKISpirit Healer
]],
    [15988] = [[
qfDmLPGordun
zVPFLNDarrok
]],
    [15990] = [[
qJHcJ4Sergei
qzH4J4Envoy Ducal
/zNHJ/Katja
]],
    [15992] = [[
lAC4J+Image of Drakuru
]],
    [16003] = [[
4leIHwKontokanis
8/ahHsRokhan
]],
    [16009] = [[
2wNPMZSpirit Healer
]],
    [16012] = [[
68UdMWSpirit Healer
]],
    [16013] = [[
I3YUH9Snow Tracker Grumm
]],
    [16016] = [[
Vzd8G1Bixie Wrenchshanker
]],
    [16017] = [[
6kXfGnTinky Wickwhistle
]],
    [16020] = [[
EbR5GpMistie Flitterdawn
HLUNGpAbner Fizzletorque
HtXsGtKara Thricestar
J9URGpWillis Wobblewheel
KLYkGtChief Engineer Galpen Rolltie
RRTlGqToby "Mother Goose" Ironbolt
TNQ3GqCrafty Wobblesprocket
UdRcGqJinky Wingnut
UnTxGr"Charlie" Northtop
UtUyG4Fizzcrank Fullthrottle
VrQ6GqMordle Cogspinner
ZYRyGwFizzcrank Paratrooper
fmbJGuSpirit Healer
jCRgHYFizzcrank Paratrooper
]],
    [16022] = [[
KlTKHNLongrunner Proudhoof
KpSeHMGrunt Ragefist
]],
    [16023] = [[
r+S8GNWinterfin Gatherer
9kXiGNWinterfin Gatherer
]],
    [16980] = [[
96eYHBImage of Drakuru
]],
    [16983] = [[
AMNAIySpirit Healer
tHSCI7Veira Langdon
tJROI7Balfour Blackblade
uBMxI7Maevin Farmoon
vpM1I7Tiernan Anvilheart
xxN0I7Explorers' League Surveyor
x9MvI7Brugar Stoneshear
zDNCI7Torthen Deepdig
5rMJJGSamuel Clearbook
6VRdJDSquire Percy
7fRhJDSquire Walter
9DOVJDQuartermaster McCarty
+NQyJDPrivate Arun
/pPRJDCaptain Gryan Stoutmantle
]],
    [16986] = [[
rEN6J0Image of Drakuru
]],
    [16988] = [[
CbS5LGCommander Bargok
EvXELDAumana
F7TzLGLurz
G1SwLGGrekk
]],
    [16990] = [[
NdHmKNCaged Prisoner
]],
    [16991] = [[
dVFSJFCaptured Trapper
]],
    [16992] = [[
P8IaIuSpirit Healer
]],
    [16995] = [[
9xYqI2Crusader Valus
]],
    [16996] = [[
/8GXI6Spirit Healer
]],
    [16999] = [[
spfhHZLegion Commander Tyralion
]],
    [17000] = [[
xHAcHW"Wyrmbait"
]],
    [17004] = [[
ced5IeSpirit Healer
]],
    [17005] = [[
/hQVJTDerek Rammel
]],
    [17006] = [[
Y3OiIWSerinar
]],
    [17009] = [[
HcEIMIThe RP-GG
]],
    [17012] = [[
E8ZhMFThe RP-GG
]],
    [17017] = [[
QNYpGpLongrunner Bristlehorn
]],
    [17020] = [[
w9aoF0Farseer Grimwalker's Spirit
]],
    [17021] = [[
cLAQGBBonker Togglevolt
]],
    [17022] = [[
eTJmHhKimbiza
i1JzHhOverlord Bor'gorok
j3H9HhBreka Wolfsister
ljPsHiKorag Keeneye
l1OlHiSupply Master Taz'ishi
mlJaHiMatron Magah
m1LTHiVrok
npI6HiDrigoth
oMDRHiSpirit Healer
olKSHiOrtrosh
rDFDHhSpirit Talker Snarlfang
unfwHPImperean
]],
    [17023] = [[
AQazGNWinterfin Gatherer
CRV5GRKing Mrgl-Mrgl
CkXwGTWinterfin Gatherer
DvZOGRAhlurglgr
FRauGQBrglmurgl
FQZCGRWinterfin Gatherer
FadwGQWinterfin Gatherer
FsSPGRWinterfin Gatherer
]],
    [17024] = [[
DCCuF5Winterfin Gatherer
HUE7FdWinterfin Gatherer
KDAgGRCleaver Bmurglbrm
LADIGPWinterfin Gatherer
M2BhGQWinterfin Gatherer
NxAvGRMrmrglmr
O8DWGPWinterfin Gatherer
QKJ6E4Winterfin Gatherer
VSCYGKWinterfin Gatherer
]],
    [17977] = [[
DKZVJESasha
]],
    [17982] = [[
YrTSJTFallen Earthen Warrior
]],
    [17984] = [[
Qpb1LbTur Ragepaw
WnLZJkPetrov
]],
    [18002] = [[
U3HdIINarf
VlDhIHTroz
WxDoIJXink
YbF4IMZivlix
]],
    [18003] = [[
QNRqIJNozzlerust Supply Runner
0+fgIiSpirit Healer
]],
    [18005] = [[
WOccKVStormwind Captain
W7cWKVHighlord Bolvar Fordragon
]],
    [18021] = [[
1aLdFbSpirit Healer
]],
    [18981] = [[
KVNKGrHarrison Jones
djaQJsSurveyor Orlond
]],
    [18982] = [[
HnFmLsKurun
]],
    [18987] = [[
lkEdKpCrusade Recruit
5aKGKnCrusade Recruit
]],
    [18988] = [[
TUOFKySpirit Healer
shEYK2Captain Brandon
76BlKnCrusade Recruit
]],
    [18997] = [[
qPe2JyGalendror Whitewing
t8PzJxSpirit Healer
vnXXJsScout Yribria
wJWCJsLanudal Silverhart
zrWVJsAniduria
0bUlJsMiura Brightweaver
]],
    [19001] = [[
HzE/IUZort
LZH7IaKo'char the Unbreakable
]],
    [19004] = [[
TZR/J/Numo Spiritbreeze
]],
    [19005] = [[
I4H+J3Saurfang the Younger
]],
    [19008] = [[
6UfZMASpirit Healer
7tReL+Arzo Safeflight
]],
    [19013] = [[
6wRtMBSpirit Healer
]],
    [19014] = [[
n3MwL7Herzo Safeflight
p8P6MESpirit Healer
]],
    [19017] = [[
qASSE1Spirit Healer
]],
    [19018] = [[
x1O+EMTracker Gekgek
]],
    [19021] = [[
sHP2E4Lightningcaller Soo-met
]],
    [19023] = [[
G1CIFnShaman Jakjek
]],
    [19982] = [[
ggX6MeFrost Leopard
hwbeMVIcepaw Bear
wiOCMqIcepaw Bear
yIcDMMIcepaw Bear
5CTzMXFrost Leopard
62PPMhIcepaw Bear
]],
    [19983] = [[
GkTRLsFrost Leopard
KeVwLwFrost Leopard
XuA3MSFrost Leopard
ZYNrL2Icepaw Bear
aOHlMIIcepaw Bear
f0OLL6Frost Leopard
ggQQL5Frost Leopard
isRbL5Icepaw Bear
rEWVL7Icepaw Bear
vuIPMDIcepaw Bear
x+AuMEFrost Leopard
]],
    [19985] = [[
zEHPMDHar'koa
]],
    [19986] = [[
h1GuK0Dr. Rogers
iZKdK0Captain Rupert
ljJWK0Specialist Cogwheel
llKlK0Sergeant Moonshard
1waoK6Crusade Recruit
6kYcK8Crusade Recruit
98fjK6Crusade Recruit
]],
    [19987] = [[
HcO0KiCrusade Recruit
M/GkKpCrusader Lamoof
NQE+KpCrusade Recruit
QOaLKiCrusade Recruit
dOUxKiCrusade Recruit
iYLEKlCrusade Recruit
o2S9KnCrusade Recruit
q4CzKsCrusade Recruit
tqH+KpCrusade Recruit
3xYuKpCrusader Jonathan
]],
    [19988] = [[
CCGjKnCrusade Recruit
DyIxKoCrusade Recruit
G6GtKnCrusade Recruit
H8LpKnCrusade Recruit
PXAWKpCrusader Josephine
RmJsKnCrusade Recruit
aiHCKnCrusade Recruit
]],
    [19989] = [[
/daLLASub-Lieutenant Jax
]],
    [19991] = [[
DtOYJ9Elizabeth Hollingsworth
EHNVJ9Chad Carter
FjL3J9Amarante
GbLgJ9Lapu Stormhorn
G3MUJ9Crusader Lord Lantinga
HpMIJ9Chief Rageclaw
H/NGJ9Elder Shaman Moky
IJLgJ9Vincent Huber
IrMqJ9Brady Ironcrock
KnMBJ9Lessien
RxNEJ/Sergeant Riannah
SFMHJ/Danica Saint
d8VbKFSpirit Healer
]],
    [19993] = [[
JPZCJ/Gristlegut
]],
    [19994] = [[
TpbuKDScabbard
U5ZrKDMulch
U7b3KDBloodrose Datura
VrcsKDSquirmworm
WfZkKDCorpsedust
W9dPKCStefan Vadu
YVZlKCDeathdrip
YvdnKCBaneflight
a/cgKDCorrosion
bbblKCSpiked
]],
    [20001] = [[
CNbtJORavaged Crystalline Ice Giant
]],
    [20008] = [[
FUQVMXSpirit Healer
]],
    [20010] = [[
8wWsMpThe RP-GG
]],
    [20011] = [[
88XxMpThe RP-GG
]],
    [20017] = [[
UlV3E2Shaman Partak
fLRqE8Grakjek
j9T6E7Elder Harkek
lhSvE9Rejek
ljWkE9Rarkag
oJWtFAHigh-Shaman Rakjak
ovV6FATanak
rNTyE1Vekgar
tZKJEuCaptive Crocolisk
]],
    [20022] = [[
6xWzFGOracle Soo-rahm
]],
    [20982] = [[
E0UVMQIcepaw Bear
K2YEMFIcepaw Bear
M6aAMCFrost Leopard
PCT0MLIcepaw Bear
TISlMMFrost Leopard
bOf5L9Icepaw Bear
feSoMAIcepaw Bear
hQWEMBIcepaw Bear
iAPvMDFrost Leopard
kAdvMAFrost Leopard
]],
    [20983] = [[
K0KzL7Icepaw Bear
LCeML7Icepaw Bear
NsarL7Frost Leopard
QoBNL9Frost Leopard
UYWKL7Icepaw Bear
UaMwL8Frost Leopard
dWLxL7Icepaw Bear
egRNL8Frost Leopard
i4fTL8Spirit Healer
k8FWL+Frost Leopard
]],
    [20985] = [[
iAdQL8Frost Leopard
qwX1L9Frost Leopard
5kUAL9Frost Leopard
8aYGL6Frost Leopard
8sMCL+Frost Leopard
]],
    [20986] = [[
F4fSK6Crusade Recruit
HmFQL+Frost Leopard
JscsK8Crusade Recruit
TSILL7Frost Leopard
U+COL8Frost Leopard
jGElL8Frost Leopard
]],
    [20987] = [[
Y4FSK1Crusade Recruit
]],
    [20988] = [[
R0JLKwDrakkari Corpse
fsP4KlDrakkari Corpse
pdIcKmCaptain Grondel
qWTHKmDrakkari Corpse
zkYwKiDrakkari Corpse
7ud6KiDrakkari Corpse
9aIOKiDrakkari Corpse
]],
    [20989] = [[
APZtLAKevin Weaver
BPY8LAClaudia Bloodraven
BdXnLANoggra
HbUvLAAlanna
IjSwLAHaley Copperturn
IrTuLAArlen Brighthammer
P5e6LACommander Falstaav
QZXWLDMagister Teronus III
RQV0LDRimblat Earthshatter
RoV9LDRayne
SLWBLDCrusade Commander Korfax
SiWHLDEitrigg
SvZoLDCommander Kunz
TrU6LBAvenger Metz
VvWHLDMarissa Everwatch
bJYCLDHexxer Ubungo
drZiLAFala Softhoof
e9UhLAAidan Steeleye
fJTALBApprentice Pestlepot
k7RoLAGurric
moMJKlDrakkari Corpse
xsOSKlDrakkari Corpse
]],
    [20992] = [[
o1XOJ+Crusader MacKellar
pjXiJ+Engineer Reed
]],
    [20993] = [[
tcW1KCSpirit Healer
]],
    [20997] = [[
01JKJfSkymaster Baeric
1pKWJfAlanura Firecloud
1sWYJPSpirit Healer
4FLwJfFelindel Sunhammer
5DNJJfScout Ordimbral
+pIWJfMarisalira
]],
    [21002] = [[
8xW2QcPaymaster Chang
9NWAQdTeller Almeida
9lXlQcPaymaster Amadi
9/W5QdTeller Gee
+9XxQdTeller Plushner
]],
    [21008] = [[
/kE/SuMyralion Sunblaze
]],
    [21011] = [[
RIDGM0Spirit Healer
ogJ+OVSpirit Healer
]],
    [21014] = [[
jmApGDSpirit Healer
6ARQEdMosswalker Victim
]],
    [21015] = [[
n1fxG7Cultist Corpse
]],
    [21017] = [[
GGS1ENInjured Rainspeaker Oracle
IWETEGInjured Rainspeaker Oracle
JWb2EPInjured Rainspeaker Oracle
UyUZEKInjured Rainspeaker Oracle
YKDrEEInjured Rainspeaker Oracle
YiNuEGInjured Rainspeaker Oracle
/ZcoEHSoo-yum
]],
    [21018] = [[
IlKyEWShaman Vekjik
azPQDOTamara Wobblesprocket
fLSJDOPilot Vic
gZRKDOMarvin Wobblesprocket
pEekDMSpirit Healer
]],
    [21020] = [[
0BKDEPMonte Muzzleshot
]],
    [21022] = [[
psQVFCGrimbooze Thunderbrew
qXQ8FC"Tipsy" McManus
q9OsFCDrostan
rDNxFEDebaar
sFNXFEMardan Thunderhoof
txQrFCKorg the Cleaver
ulNLFFHadrius Harlowe
vlQdFFPurser Boulian
xTQ8FFBuck Cantwell
x9P3FFChad
0GOmFIHemet Nesingwary
07Y1FMThe Spirit of Gnomeregan
1VYFFMWeslex Quickwrench
1ZXzFLProfessor Calvert
+IaqFRSpirit Healer
]],
    [21985] = [[
B+UEL+Frost Leopard
HsN6L7Frost Leopard
bFenMTChronicler To'kini
coc5MTHar'koa
lNeOMTMaaka
]],
    [21986] = [[
aDBlMTWitch Doctor Khufu
cjEoMUAsgari
fJCCMTCo'man
gRCpMTPan'ya
ibBYMTBa'kari
nrCPMTElement-Tamer Dagoda
pdDxMWScalper Ahunae
]],
    [21987] = [[
oIE5L8Spirit Healer
]],
    [21988] = [[
EgN9KiDrakkari Corpse
HSRyKiDrakkari Corpse
noGbKuWodin the Troll-Servant
oGGsKuGurgthock
]],
    [21989] = [[
C6NwKlDrakkari Corpse
IIAIKiDrakkari Corpse
KECXKiDrakkari Corpse
PmLkKlDrakkari Corpse
UURqKpDrakkari Corpse
b8IZKlDrakkari Corpse
dMN7KlDrakkari Corpse
]],
    [21990] = [[
SWLbKwSpirit Healer
]],
    [21993] = [[
pHYuJ7Gymer
]],
    [21994] = [[
eRG3J8Gerk
]],
    [22001] = [[
qjZyQlJean Pierre Poulain
rXdTQhOfficer Van Rossem
tVYrQjAludane Whitecloud
t1bLQjHira Snowdawn
w1eyQhArcanist Alec
xNezQhLinda Ann Kastinglow
yfccQiArchmage Pentarus
0dblQiSky-Reaver Klum
2ta+QQAwilo Lon'gomba
3jbEQQMisensi
7xdqQgAbohba
9laAQSMato
/RZSQSHamaka
/5b1QSMimbihi
]],
    [22002] = [[
BzbDQSLaire Brewgold
DNbUQSCoira Longrifle
GhQeQYAbra Cadabra
HZOXQYBragund Brightlink
IJNZQYMatilda Brightlink
IVP4QYShen Kang Cheng
I7NoQYValerie Langrom
J3ajQdCaliel Brightwillow
KJOAQYRafael Langrom
K/MAQY"Red" Jack Findle
QZIHQeArchmage Lan'dalock
RZZXQTDerek Odds
RpXQQWStefen Cotter
S1MhQXMarcia Chase
S5ZcQTKatherine Lee
UhD8QdWarden Alturas
U5UzQWInzi Charmlight
U7JkQgWalther Whiteford
U9KrQZValaden Silverblade
VDVOQWIsirami Fairwind
VZWCQWMarcella Bloom
VjLCQZBartram Haller
VlKbQZKerta the Bold
W7TEQWCrafticus Mindbender
XRTFQWGrezla the Hag
YVdzQSDaros Moonlance
aTUGP1Angelo Pescatore
b3UAP0Sebastian Bower
cPVMQUWindle Sparkshine
cZaEQhArcanist Tybalin
dxJYQaMagus Fansy Goodbringer
dzW5QTApplebough
e3W4P7High Warlord Uro
e7XNP7Narisa Redgold
fdQyQlNinsianna
fndLQeEnchanter Isian
fxNSQlOrton Bennet
fzZhP7Ajay Green
f1bhQSEndora Moorehead
f5IIP3Blazik Fireclaw
gHcnQTHagatha Moorehead
gjbdQeArcanist Firael
gjP2QaDebbi Moore
grdKQeArcanist Ivrenne
gtOkQaElizabeth Ross
hNc/QeArcanist Adurin
hTBSQeArchmage Timear
hXbzQeArcanist Uovril
hncRQeArcanist Miluria
hpbwP8Binzik Goldbook
htNtQaArchivist Betha
h/OZQaAndrew Matthews
irb1P7Usuri Brightcoin
i/PGQlBrammold Deepmine
jHH6QaAerith Primrose
jLFOQcDagna Flintlock
kvEbQcAemara
kxCeQSGoldlilly Gleamingfell
lDCXQSDorfus Alphamage
lzFKQcJarold Puller
nRcdP7Rin Duoctane
oFJqPzSchembari "Uncle Sal" Shearbolt
oNVaQiNorvin Alderman
pHTbP2Sarah Brady
pJWTQXPaldesse
pPWJP7Metopious Loreseeker
pZVFQXKarandonna
phWMQXRueben Lauren
plWdQiShandy Glossgleam
pzK8Pz"Baroness" Llana
pzWSP7Lofwyr Le'Fleur
qdanQRKitz Proudbreeze
qxKeQdWarcaster Fanoraithe
qxahQRThe Magnificent Merleaux
rLPJQYAdorean Lew
rjPLQYBitty Frostflinger
r7U8PzMinzi the Minx
sDJJQcArchmage Celindra
shUmQXClockwork Assistant
sxKhQdJessa Weaver
tBUmQiSheddle Glossgleam
tVVnQiChameli Banaphash
tjVEQXJepetto Joybuzz
t1NbPz"Techs" Rickard Rustbolt
xvRGPzNixi Fireclaw
xvXMPz"Dapper" Danik Blackshaft
ydHQQcMei Francis
zPbUQSIldine Sorrowspear
z5btQSVanessa Sellers
1FMRP8Natalie Tootiblare
1JJHQbDarthalia Ebonscorch
1RJSQbArchmage Tenaj
1lL+P9The Chooch
1nbDQSEnchanter Nalthanis
1/PbQYAmisi Azuregaze
2kfhQRSpirit Healer
2xGgQdBreanni
3HWIPzAdamman the Trader
3PAePoKaye Toogie
3RUrPzRamik Slamwrench
3ZTbPzKanika Goldwell
4Nc/QRAngelique Butler
47FsQdTassia Whisperglen
49QrQYArille Azuregaze
5DWoQTEmeline Fizzlefry
5PYZQTProfessor Pallin
5XWjQTSabriana Sorrowgaze
6NYhQTLarana Drome
6pYXQTJessica Sellers
7xZXQTTimothy Jones
8fftQYLinna Bruder
81MIQaFialla Sweetberry
87ZQQTTiffany Cartier
9FemQRDominique Stefano
9HduQQAinderu Summerleaf
9hXCQVDorothy Egan
95ZpQTHarold Winston
+DWxQVEdward Egan
+ReEQQCharles Worth
+lYeQTPatricia Egan
+mSgI6Spirit Healer
/TURP3Washed-Up Mage
/tdlQQLalla Brightweave
]],
    [22003] = [[
CiD+QeArathi Basin Portal
CuCfQeWarsong Gulch Portal
EyFdQeAlterac Valley Portal
HCDXQeStrand of the Ancients Portal
ICFeQfEye of the Storm Portal
KiEtQeIsle of Conquest Portal
NNAXQYGrand Marauder Sai
ONA9QYArcanist Braedin
iWKRTyArchmage Vargoth
l3I6Q4Zidormi
pHD6QmVereesa Windrunner
pdDzQmRhonin
qJDGQmArchmage Aethas Sunreaver
qnJaQ4Archmage Alvareaux
tNDJQJIllusionist Karina
tlDKQJJoboba Mezbreaker
]],
    [22008] = [[
FKHRSuCaladis Brightspear
oICrA3Matthias Lehner
]],
    [22013] = [[
csf8GGMosswalker Victim
fydSGGMosswalker Victim
i8cHGGMosswalker Victim
n0buGHMosswalker Victim
sSctGIMosswalker Victim
u6fQGIMosswalker Victim
]],
    [22014] = [[
WWNdFzMosswalker Victim
ZeCUF/Mosswalker Victim
ZeGwF/Mosswalker Victim
b+dmFYMosswalker Victim
cMYqFjMosswalker Victim
diUaFsMosswalker Victim
eEIMGAMosswalker Victim
fWDoGAMosswalker Victim
iCH9GAMosswalker Victim
iOA6GHMosswalker Victim
kcEgGEMosswalker Victim
muCEGFMosswalker Victim
osLSF9Mosswalker Victim
wCDVGJMosswalker Victim
wGFVGIMosswalker Victim
ymH5GKMosswalker Victim
y0KpGLMosswalker Victim
0cAuGTMosswalker Victim
1UJmGLMosswalker Victim
22RWGBMosswalker Victim
3KFxGXMosswalker Victim
5gDOGXMosswalker Victim
6GIxGNMosswalker Victim
7ALyGNMosswalker Victim
9QAUGXMosswalker Victim
9cDuGYMosswalker Victim
/0BdGYMosswalker Victim
]],
    [22015] = [[
QeDvFOMosswalker Victim
]],
    [22016] = [[
9BCkE7Avatar of Freya
]],
    [22017] = [[
ELfsEMOracle Soo-nee
EtY4EJHigh-Oracle Soo-say
GbY6EIGeen
IHetEHLoomee
LRb0EISoo-jam
XhbPEYOracle Soo-dow
]],
    [22989] = [[
BiZLK0Argent Soldier
SwX4K1Argent Soldier
loZqK/Argent Soldier
l0XpK/Argent Soldier
nuLZLAArgent Soldier
pAWKLBArgent Soldier
pUauLBArgent Soldier
r9ZCK/Corporal Maga
sHYyK/Sergeant Stackhammer
swWLK/Argent Soldier
toYRK/Argent Soldier
]],
    [22990] = [[
KdWqK2Captain Arnath
LhaYK2Alchemist Finklestein
rUAiK/Argent Soldier
]],
    [22991] = [[
vDaRM3Gorebag
/0dTNeCaptured Drakkari Chieftain
]],
    [22992] = [[
4EC2NeCaptured Drakkari Chieftain
8+MAMyOverlord Drakuru
]],
    [22995] = [[
0ZaFMkXark Bolthammer
03ZgMkJeer Sparksocket
4VYZMjGretchen Fizzlespark
5HaEMjHeksi
6RXAMjGrillix Bonesaw
7HY4MjSmilin' Slirk Brassknob
]],
    [22997] = [[
lTOeMCJanks
]],
    [23000] = [[
tGL2MCSpirit Healer
]],
    [23001] = [[
AHZdQSUmbiwa
ALffQSUda the Beast
AnZMQSKyunghee
BJa4QSMagister Hathorel
K5fbQaMagister Sarien
MPfpQaMagister Arlan
MXfEQaMagister Brasael
NVfeQaMagistrix Lambriesse
]],
    [23002] = [[
ADLiQaChristi Stockton
AVXUQTLinzy Blackbolt
AdPYQYGrindle Firespark
A1PbQYFabioso the Fabulous
BBNUQZKizi Copperclip
BjKfQaLucian Trias
CzeIQdNamha Moonwater
EZOZQXAimee
EvT4QUPalja Amboss
ExUZQTImindril Spearsong
E9czQRBraeg Stoutbeard
FDfjQRDiane Cannings
FhaCQTFrozo the Renowned
FgIJQlEye of the Storm Portal
FtfdQRDerik Marks
GJdkQRRanid Glowergold
GPFTPyDarahir
GVcdQRWhirt the All-Knowing
GXUiQUAlard Schmied
GwFiQlIsle of Conquest Portal
HPSkQTAnthony Durain
HfTxQUDubin Clay
Hhf/QZAndellion
HtS3QUHorace Hunderland
IFTSQUGriselda Hunderland
I1brQSTimofey Oshenko
JJYiQTJedidiah Handers
JbHsQlMagister Surdiel
JvEnQRSorn Proudmane
J7bcQTReginald Arcfire
J7bcQTBrassbolt Mechawrench
J9abQSDidi the Wrench
KFI/PyScout Nisstina
KHbpQSBryan Landers
KKJMQlArathi Basin Portal
KZalQSFindle Whistlesteam
K/ZLQTDorian Fines
LBFwPyAlchemist Cinesra
LDIOPyHexil Garrot
LjH+PyPazik "The Pick" Prylock
M1AJQaMagistrix Vesara
OhAAQaEnchanter Erodin
QKHMQlHorde Warbringer
RVGzQlHigh Arcanist Savor
VsEFQmStrand of the Ancients Portal
XbK+QbTeller Althiellis
YJL4QbTeller Hanners
YUF9QlAlterac Valley Portal
Y1MzQbTeller Rames
ZXMAQbPaymaster Alstein
ZkDEQlWarsong Gulch Portal
]],
    [23003] = [[
ENAdQZManfred Staller
]],
    [23021] = [[
FjAjEtEngineer Helice
]],
    [23985] = [[
ywcTMMIcepaw Bear
]],
    [23986] = [[
xQF/MIIcepaw Bear
]],
    [23987] = [[
4fHwMVSpirit of Rhunok
]],
    [23989] = [[
IUY+K1Argent Soldier
I6L3LBArgent Soldier
KwH0LBArgent Soldier
M8YIK1Argent Soldier
OucnKzArgent Soldier
O0RCKzArgent Soldier
QYTRKzArgent Soldier
RwKEK/Argent Soldier
ZeOWK/Argent Soldier
aOJaK/Argent Soldier
guMuK9Argent Soldier
qEKaK/Argent Soldier
1gKzK/Argent Soldier
+sLQK/Argent Soldier
]],
    [23990] = [[
GEZgLFArgent Soldier
L8UgLEArgent Soldier
VUSaLFArgent Soldier
WMGxK/Argent Soldier
bWCRK/Argent Soldier
]],
    [23991] = [[
I2bZNeCaptured Drakkari Chieftain
QIaOMzCaptured Drakkari Chieftain
TKaHMzCaptured Drakkari Chieftain
WacSMyCaptured Drakkari Chieftain
]],
    [23992] = [[
FcLUNeCaptured Drakkari Chieftain
PqKQNeCaptured Drakkari Chieftain
]],
    [23995] = [[
BTcFMjPlip Fatpurse
Bhb0MjNilika Blastbeaker
CPaUMjRicket
IvcXMrRoxi Ramrocket
LPb7MqSkizzle Slickslide
L9cOMq"Honest" Max
]],
    [23999] = [[
EpYPMUAedan Moran
HXX1MUSupply Officer Thalmers
PreCMqArch Druid Lilliandra
bdcjMqDurik Bronzebomb
erabM1Veteran Crusader Aliocha Segard
gJdCMrCrusader Marisse
]],
    [24000] = [[
RlA8MqSister Colleen Tulley
]],
    [24001] = [[
65aJOUMarshal Ivalius
8fYsOSQuartermaster Vaskess
8tZzOUWarlord Hork Strongbrow
]],
    [24009] = [[
3ADBNpMatthias Lehner
]],
    [24010] = [[
YIMWPKHighlord Tirion Fordring
]],
    [24017] = [[
f6HBFKSpirit Healer
]],
    [24019] = [[
FRcnEvMistcaller Soo-gan
]],
    [24020] = [[
ZoGYE9Spirit Healer
]],
    [24022] = [[
1mBTHWSpirit Healer
]],
    [24981] = [[
1+ITNTSpirit Healer
]],
    [24986] = [[
AiBcMJIcepaw Bear
]],
    [24989] = [[
NCLDLBArgent Soldier
SUXbLIArgent Soldier
WwR/LIArgent Soldier
]],
    [24995] = [[
BDTtM6Tore Rumblewrench
H4LrNQSpirit Healer
5uDuMcInjured Goblin Miner
9gVAM7Injured Goblin Miner
]],
    [24996] = [[
ieQBPLFrostborn Scout
]],
    [24997] = [[
hICUP0Frostborn Scout
]],
    [24998] = [[
z3dCVqFjorlin Frostbrow
/RZLVtYorg Stormheart
]],
    [24999] = [[
85FsVIBrandig
9VF7VIDagni Oregleam
9hC0VFGlorthal Stiffbeard
/zIMVKRutner Steelpick
]],
    [25001] = [[
ATaBORPenumbrius
GqXAOPHighlord Tirion Fordring
]],
    [25003] = [[
dyTsK6Dying Soldier
]],
    [25004] = [[
NAUJKuDying Berserker
TeJxKlDying Soldier
VaW1KtDying Soldier
eQZBKvDying Berserker
e+S3KjDying Soldier
iGY4KtDying Soldier
iaOoKjDying Soldier
lIaFKuDying Berserker
n4WdKnDying Soldier
qIVuKlDying Berserker
qMK4KlDying Soldier
wiXFKnDying Soldier
0aTLKiDying Soldier
0uSpKiDying Berserker
2eM0KhDying Soldier
+eN5KhDying Soldier
]],
    [25008] = [[
J5CMPDVereth the Cunning
]],
    [25012] = [[
+NSNS7Crusader Olakin Sainrith
/jTFS7Darkrider Arly
]],
    [25019] = [[
MFc1FQZootfizzle
NdbmFQDorian Drakestalker
NxdFFQColvin Norrington
]],
    [25983] = [[
7RehNjNofal
7ZdJNjRafae
+nf+NjTol'mar
]],
    [25993] = [[
eJXlTEThyra Kvinnshal
edYkTFIva the Vengeful
iRL8TFAstrid Bjornrittar
pFWVTBSigdis the Trader
tYN7THBrunnhildar Bearhandler
w+QLTHBrunnhildar Bearhandler
yAb2TGVictorious Challenger
16ZGTHVictorious Challenger
6ZJTTHFylla Ingadottir
6bZQTFAgnetta Tyrsdottar
]],
    [25994] = [[
yXAQTGWarsmith Sigfinna
]],
    [25995] = [[
I4OIMfInjured Goblin Miner
]],
    [25998] = [[
CZfVVSFaldorf Bitterchill
HRfgVLArchaeologist Andorin
PrfvVFVelog Icebellow
]],
    [25999] = [[
BzI3VLCorig the Cunning
DrHWVIBoarmaster Bragh
DzG9VHGunda Boldhammer
HdF5VGRork Sharpchin
LFA1VELagnus
]],
    [26003] = [[
Mef5KuDying Soldier
YQc4K/Dying Soldier
j4dNLDDying Soldier
lGW9LZDying Soldier
2yXULZDying Soldier
]],
    [26004] = [[
DMH5KnDying Soldier
D2MaKjDying Berserker
FYdgKqDying Soldier
LeM4KmDying Soldier
SAUrKjDying Soldier
SOFJKtDying Soldier
SkNFKlDying Soldier
VCNhKlDying Berserker
XUdMKmDying Soldier
fGZpKnDying Soldier
giFTKwDying Soldier
keNgKqDying Soldier
peJnKuDying Soldier
qEDyK2Dying Berserker
qOPqKpDying Soldier
r8eTKrDying Soldier
siLNKuDying Soldier
tkCBK8Dying Soldier
tuT0KpDying Soldier
9ADNLBDying Soldier
]],
    [26005] = [[
IqCeK3Dying Soldier
]],
    [26006] = [[
akd+PRBlight Falconer
0aX/OsBlight Falconer
]],
    [26007] = [[
mdJtPTGeargrinder's Jumpbot
mvJtPUFrazzle Geargrinder
/ma2OYSaronite Mine Slave
]],
    [26013] = [[
PdPfQ8Father Kamaros
0dfPRwMargrave Dhakar
]],
    [26983] = [[
PDfrNwChronicler Bah'Kini
]],
    [26984] = [[
OvAINvHa'wana
]],
    [26992] = [[
c4fGTHVictorious Challenger
fccXTHVictorious Challenger
mqb4TGVictorious Challenger
qZNvSUBrijana
rtN3SWIcefang
t8ffTHVictorious Challenger
]],
    [26993] = [[
IEGvTHVictorious Challenger
LqFsTHVictorious Challenger
U+F5TGVictorious Challenger
d6KbTGVictorious Challenger
icAmTIVictorious Challenger
ndLUTGKari the Beastmaster
sFB3TFGretta the Arbiter
yjT1TFLodge-Matron Embla
]],
    [26994] = [[
CiALTULok'lira the Crone
EXbhTPMildred the Cruel
sIM6UsSpirit Healer
4XacUkThe Guardian's Charge
]],
    [26995] = [[
EwJrS5Lok'lira the Crone
]],
    [26996] = [[
eMXOUHFrostborn Scout
]],
    [26997] = [[
Hsa8UlSpirit Healer
3MS6TOFrostborn Scout
]],
    [26998] = [[
4gM0TfFrostborn Scout
]],
    [26999] = [[
psO8ShSpirit Healer
]],
    [27000] = [[
J1FySrDrom Frostgrip
]],
    [27006] = [[
0EelOnBlight Falconer
]],
    [27007] = [[
AAYgOdSaronite Mine Slave
AcceOXSaronite Mine Slave
BIeROWSaronite Mine Slave
DoZiObSaronite Mine Slave
EWUaOfSaronite Mine Slave
EseUOZSaronite Mine Slave
EyWQObSaronite Mine Slave
G6fnOZSaronite Mine Slave
HIavOWSaronite Mine Slave
HuTFOhSaronite Mine Slave
I9dYOYDarkspeaker R'khem
Kka4OaSaronite Mine Slave
KwUMOeSaronite Mine Slave
K+P3OhSaronite Mine Slave
LASHOkSaronite Mine Slave
MOYwOaSaronite Mine Slave
NeTaOeSaronite Mine Slave
OYOTOlSaronite Mine Slave
Suf9ObSaronite Mine Slave
SwNcOqSaronite Mine Slave
TcZuOeSaronite Mine Slave
UCPBOiSaronite Mine Slave
UiXdOeSaronite Mine Slave
Vie5OdSaronite Mine Slave
VoblOcSaronite Mine Slave
WAWHOfSaronite Mine Slave
WwdPOdSaronite Mine Slave
XuYlOuSaronite Mine Slave
X6RNOhSaronite Mine Slave
YmUYOhSaronite Mine Slave
Y6AeOQBlight Falconer
cKUcOiSaronite Mine Slave
dQWyOxSaronite Mine Slave
dWP9OjSaronite Mine Slave
f+S+OgSaronite Mine Slave
]],
    [27008] = [[
OKAgOXSaronite Mine Slave
afROQEThunderbomb's Jumpbot
avRUQEBlast Thunderbomb
3cHSP+Blight Falconer
]],
    [27014] = [[
7uNdTCSpirit Healer
]],
    [27989] = [[
QYUAR9Frostworg
]],
    [27990] = [[
kkdXSAFrostworg
ouSXR+Frostworg
2EFVR+Frostworg
56XkSAFrostworg
]],
    [27991] = [[
p3fHSMInjured Icemaw Matriarch
]],
    [27999] = [[
tuT/SaValkyrion Harpoon Gun
v0e6SbValkyrion Harpoon Gun
]],
    [28000] = [[
y6A5SbValkyrion Harpoon Gun
]],
    [28004] = [[
W9TGLNRefurbished Demolisher
XBTILNWrecked Demolisher
iOTTLUMatthias Lehner
]],
    [28005] = [[
ZJcYLRSkybreaker Squad Leader
cPeFLPGround Commander Koup
hzeGLTSkybreaker Troop Transport
]],
    [28007] = [[
BwBWOgBlight Falconer
EUKsPJBlight Falconer
a0O+PGBlight Falconer
ceb5PLBlight Falconer
]],
    [28008] = [[
PcOrPHSpirit Healer
]],
    [28014] = [[
UWb0PuSlumbering Mjordin
VGaQPuSlumbering Mjordin
YmYsPuSlumbering Mjordin
ZaeuPuSlumbering Mjordin
lIedPtSlumbering Mjordin
vEUAP5Slumbering Mjordin
yQdpP6Slumbering Mjordin
+sOPQESlumbering Mjordin
]],
    [28015] = [[
FgFrPhSlumbering Mjordin
HaEWPhSlumbering Mjordin
KuEMPiSlumbering Mjordin
KyI0PhSlumbering Mjordin
M6CmPiSlumbering Mjordin
QMHWPiSlumbering Mjordin
QuBFPjSlumbering Mjordin
UsHHPjSlumbering Mjordin
YoFjPjSlumbering Mjordin
gCCbPuSlumbering Mjordin
jeEVPuSlumbering Mjordin
muELPuSlumbering Mjordin
]],
    [28016] = [[
69OSLMSetaal Darkmender
9dPSLLLord-Commander Arete
]],
    [28987] = [[
JwANUUSpirit Healer
]],
    [28993] = [[
xFW0VaTracker Val'zij
]],
    [28997] = [[
GOdJj5Thorim
]],
    [29005] = [[
sCOxLdMatthias Lehner
]],
    [29006] = [[
SSe4L2Kor'kron Squad Leader
T/fML1Ground Commander Xutjja
UdVYLuKor'kron Troop Transport
]],
    [29007] = [[
UwB2L0Kor'kron Squad Leader
]],
    [29008] = [[
wtAePoWilly Maybe
xxBhPoKibli Killohertz
zNBAPoKaren No
]],
    [29013] = [[
zzJrQgThe Bone Witch
]],
    [29014] = [[
DgTrQFSlumbering Mjordin
]],
    [29016] = [[
A5HjLKInitiate Roderick
BJOhLKUzo Deathcaller
BXHmLKInitiate Claget
BZQ9LKDreadwind
DZIJLKInitiate Gahark
]],
    [29988] = [[
T9dcZRXarantaur
dPPJZ6Ontak
dlNHZ7Wabada Whiteflower
hTN4Z6Udoho Icerunner
kDUSZqHapanu Coldwind
mDMpZ8Danho Farcloud
]],
    [29989] = [[
dnAtZSHyeyoung Parka
]],
    [29990] = [[
7YMXYESpirit Healer
]],
    [29991] = [[
UQR5ZhThorim
]],
    [29992] = [[
mODnZbSpirit Healer
]],
    [29994] = [[
tJRaeOBrann Bronzebeard
]],
    [29995] = [[
WnbsUxKhaliisi
]],
    [29996] = [[
nLb5YvApothecary Maple
n7apYwMoteha Windborn
ovafYwBoktar Bloodfury
qdcJYxPeon Gakra
qndgYwOlut Alegut
]],
    [29997] = [[
r/EcYqKabarg Windtamer
vnCRYpBloodguard Lorga
xLC6YoMarksman Udabu
]],
    [29999] = [[
JWevTzCaptive Mechagnome
OAbcT1Captive Mechagnome
QWZFT3Captive Mechagnome
TWfYTxCaptive Mechagnome
TgYrT7Captive Mechagnome
WId9TwCaptive Mechagnome
Y+fBTvCaptive Mechagnome
eubJT/Captive Mechagnome
ewZSUECaptive Mechagnome
h4bYUACaptive Mechagnome
jwZHUCCaptive Mechagnome
]],
    [30000] = [[
O+AYTyCaptive Mechagnome
]],
    [30002] = [[
0Qa1OXSpirit Healer
]],
    [30003] = [[
rgXoNTMatthias Lehner
]],
    [30008] = [[
zDBNPoRizzy Ratchwiggle
2fBMPoFringe Engineer Tezzla
]],
    [30014] = [[
SSRyQeNjorndar Proto-Drake
oOQEQdNjorndar Proto-Drake
quNFQeNjorndar Proto-Drake
]],
    [30996] = [[
NXW/VYSCRAP-E
nqDlU6Spirit Healer
]],
    [31001] = [[
y5WcPPCrusader Bridenbrad
]],
    [31002] = [[
vqf6NzMyralion Sunblaze
]],
    [31003] = [[
qhAgNxDrugan Deepdraught
taDcNxCaladis Brightspear
]],
    [31011] = [[
/+GFPtSpirit Healer
]],
    [31012] = [[
bFNbQ0Bethod Feigr
]],
    [31013] = [[
Z/C4QINergeld
xLRBQvGjonner the Merciless
]],
    [31990] = [[
nPGUYLChieftain Swiftspear
]],
    [31998] = [[
QNJ0VbAttendant Tock
v3POUXDargum Hammerdeep
xBQIUXBruor Ironbane
xLRKUXBrangrimm
yJO4UXBouldercrag the Rockshaper
2dOxUXHorgoru the Collector
6nTjUaMagorn
]],
    [31999] = [[
v0ENTaSpirit Healer
]],
    [32002] = [[
dOZAO6Sen'jin Valiant
fOchO6Silvermoon Valiant
jMWUO6Orgrimmar Valiant
nkdDO6Thunder Bluff Valiant
rmYJO6Undercity Valiant
y9SqO2Dern Ragetotem
zPTpO2Anka Clawhoof
zbTHO3Runok Wildmane
zhRAO2Mokra the Skullcrusher
ztUcO2Shadow Hunter Mezil-kree
zzRmO2Morah Worgsister
0Tf/O2Immuyak
0XVEO2Zul'tore
0ZSwO2Doru Thunderhorn
0/QyO2Akinos
1BT+O2Samamba
1VS2O2Galathia Brightdawn
1nVTO2Gahju
11STO2Amariel Sunsworn
15SpO2Magister Edien Sunhollow
2JRfO2Freka Bloodaxe
2hQbO2Handler Dretch
3MYTOzStabled Thunder Bluff Kodo
3xQkO2Deathstalker Visceri
4aYUOzStabled Silvermoon Hawkstrider
4vQUO2Sarah Chalke
4zRSO2Eliza Killian
5BURO2Girana the Blooded
5jUKO3Tylos Dawnrunner
54YTO0Stabled Orgrimmar Wolf
6TT7O2Jarin Dawnglow
6rQnO2Aneera Thuron
63TeO2Vasarin Redmorn
7FSDO2Trellis Morningsun
7UYPOzStabled Forsaken Warhorse
7XRMO2Eressea Dawnsinger
8WX+OzStabled Darkspear Raptor
8hRjO2Kethiel Sunlance
9aXnO0Stabled Sunreaver Hawkstrider
9tW5O0Steen Horngrass
/ndUOzBezzle Blastbolt
]],
    [32003] = [[
r5B3O2Huntsman Hakan
wtOvO1Huntsman Yahto
0CZvOxSen'jin Champion
0cWOOxOrgrimmar Champion
0gTfOxThunder Bluff Champion
0ucfOyUndercity Champion
3cP8OxSilvermoon Champion
8ueDOxExodar Champion
]],
    [32004] = [[
69BJO3Huntsman Lokni
+xEbO6Cellian Daybreak
/xEEO6Eadric the Pure
]],
    [32010] = [[
fHeRQfBileblow
kFfjQfMangled
oZevQfSarhule the Risen
t9boQfBoltskull
uxbPQfShambles
vHTsQfThe Leaper
wTYpQhBaron Sliver
0TPIQiKeritose Bloodblade
1/RjQfMorlia Doomwing
]],
    [32011] = [[
uJftPcEfrem the Faithful
7QGzPuVaelen the Flayed
]],
    [32012] = [[
+YNJPcTinky Wickwhistle
]],
    [32013] = [[
GDXhQHGeirrvif
]],
    [32997] = [[
/8GvU3Thorim
]],
    [32998] = [[
AZV8UbAndurg Slatechest
G3VwUaBreck Rockbrow
]],
    [33002] = [[
AldYOzMakuli
MISAO/Visiting Warlock
NnYYO/Aspirant Naradiel
NrY1O/Valiant Bressia
NraOO/Champion Faesrol
NtalO/Magistrix Iruvia
NwQqO/Visiting Warlock
TkRHO/Visiting Warlock
T/YXO/Aspirant Forudir
UPYxO/Valiant Laradia
UTaSO/Champion Isimode
UVanO/Arcanist Asarina
UpQ5O/Wilfred Fizzlebang
eUR6O0Stabled Exodar Elekk
eWSxO0Stabled Ironforge Ram
eqTaOzStabled Gnomeregan Mechanostrider
euUIO0Stabled Stormwind Steed
fgUrOzStabled Darnassian Nightsaber
f2VROzStabled Quel'dorei Steed
g5dyOzEllia Moondancer
g9duOzJenna Thunderbrew
hbVNO0Moonbell
k9QvO2Flickin Gearspanner
ljQdO3Ambrose Boltspark
l9QGO2Tickin Gearspanner
nTTOO2Caris Sunlance
nVQpO2Rillie Spindlenut
njSuO2Narasi Snowdawn
oFTpO2Hiren Loresong
oPPsO2Clara Tumblebrew
oTTHO2Savinia Loresong
pDPvO2Lana Stouthammer
pZRDO2Scout Shalyndria
p3PlO2Rollo Sureshot
p5QfO2Derrick Brindlebeard
p7RGO2Arcanist Taelis
qdROO2Avareth Swiftstrike
q9ToO2Irisee
r/P6O2Captain Joseph Holley
sJUGO2Saandos
sLRPO2Corporal Arthur Flew
srSnO2Rook Hawkfist
s7QEO2Marshal Jacob Alerius
tJT/O2Colosos
tMarO0Stormwind Valiant
tZQmO2Sir Marcus Barlowe
tbToO2Ranii
t1SCO2Jaelyne Evensong
uLRmO2Airae Starseeker
uTSZO2Illestria Bladesinger
v0XqO0Ironforge Valiant
yyeAO0Exodar Valiant
2AeOO0Exodar Valiant
2IWkO0Gnomeregan Valiant
7CcfO0Darnassus Valiant
]],
    [33003] = [[
AnJZOzJulie Osworth
AtG7OzTorgah
BeQ7OyGnomeregan Champion
CGccOxDarnassus Champion
CSUYOxIronforge Champion
CUXIOxStormwind Champion
C1ZNOySquire Cavin
EhLbOzBroxel Goldgrasp
IDVPOzThomas Partridge
IZPcOzHelidan Lightwing
JBR4OzStabled Argent Warhorse
JITxOzStabled Darkspear Raptor
JSSvO0Stabled Orgrimmar Wolf
JcQiOzStabled Quel'dorei Steed
JeXAOzStabled Darnassian Nightsaber
JgUpOzStabled Gnomeregan Mechanostrider
JoVqOzStabled Ironforge Ram
J8RTOzStabled Sunreaver Hawkstrider
KCSjO0Stabled Silvermoon Hawkstrider
KMTbOzStabled Forsaken Warhorse
KXYlOzJoseph Wilson
KcXiOzStabled Stormwind Steed
KkVJOzStabled Thunder Bluff Kodo
K4WjOzStabled Exodar Elekk
YnWMOzFanii
YnXIOzCrystal Brightspark
ZdQwOzMera Mistrunner
ZdRVOzBethany Cromwell
ZhVHOzRekka the Hammer
ZxSuOzBinkie Brightgear
Z9ZIOzAnuur
aVYTO0Oluros
aXSdOzFizzix Blastbolt
afL9OzDustin Vail
bDVwO0Kul'de
bJL2O0Meline Duskpath
dLL6O0Liere Morningsong
eTL7O0Fael Morningsong
eveDO0Fhyron Shadesong
i1HqOzIllyrie Nightfall
jDGAO0Crok Scourgebane
j6VWO1Stabled Sunreaver Hawkstrider
lEVVO1Stabled Quel'dorei Steed
oNYkO0Squire David
pdF9O0Zor'be the Bloodletter
rHQcOxJeran Lockwood
rvKpOxValis Windchaser
r9UiO0Tingiyok
vlO4OxRugan Steelbelly
]],
    [33004] = [[
A7EVO6Luuri
CpIMO6Dame Evniki Kapsalis
DDH4O6High Crusader Adelard
DdHlO7Crusader Silverdawn
ELIOO6Crusader Rhydalla
FzGfO7Justicar Mariel Trueheart
KlK8O6Argent Confessor Paletress
K3HYO7Squire Artie
LUFeO4Stabled Argent Hippogryph
N/GOO4Bognar Ironfoot
ZZOwO+Squire Danny
olGGO+Akrittok
qDD1O+Torngasak
]],
    [33010] = [[
HlI7QdRunesmith Balehammer
LLNmQcImhadria
M7PqQcInitiate Brenners
YiWhQcVaelen the Flayed
drUWQcDuchess Mynx
gPKZQcDuke Lankral
]],
    [33011] = [[
FDfrPdOnu'zun
]],
    [33012] = [[
J3F3PcSigrid Iceborn
]],
    [33994] = [[
nVasWZShavalius the Fancy
vZV3WaChester Copperpot
]],
    [34995] = [[
QaMrW0Spirit Healer
]],
  },
}
