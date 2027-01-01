-- The levels of the creatures in Creatures.lua: two signs for each line of it, in the same order, the lowest and the highest. Made by a script from AzerothCore's database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0).

local _, BN = ...

BN.CREATURE_LEVELS = {}

BN.CREATURE_LEVELS[0] = [==[
LLUU$$,,77aa$$;<EF77aaAAYYDD77MM77PPPP$$$$$$$$$$7777..FFTUST33GG77777777ii@@&&FFbb__99ZZ;;`aaakkFGZZ$$STQR<<ccBBUUIIKK77--;;AA2267KK>>$$KK//)*34VW45WXUW:;;<<=$%RS78$%;<XY^_;<UW;<67
:;788978899:[^Z[Z[9::;[^YZIJPR,-[^YZWX_`NNGGLMLMKLKLLMKLKLKLDEEFGHGHEFEFDEEFDEEFDEHHYY34$%$%9::;78<=89?@;<$$AA=>TUhhbb99LMFGDEJKGHHICDIJ<<AA66$$?@$$33TTMMHH77$%$%$%NN%%IJHJUY((((((
77aa<<$$ZZYZaa..00AACCMM//ff,,MM..IJ''aaGH++KLLL((LLBFLLUU[^YZWX<=UW^^89AB<===;<77::$%==7799AAAANO<<XX$%==01OOBBJKffZaKKOOCC^_`a_`QR9967KK-../+,()FGCCCCQQ;;IJ^_aa;<<=FGIJHIGHEFGHJK
^__`XYZ[EFPQ*+`aHIYZ>?^_=>..ABBCIJ@AAB?@BCJK220145232312BC88EFCD345667DE77ij$$++ZZ%&>>11_`[^ABAB>?NO56RS>??@44BCPQ,-QRBCRS@AOPuuuuuuZ[*+((77..Z[[^Z^^_XY^`TTffpp**ffffffYZXX[[KL[^HH
()//+,()--+,99=>-.45340112<=;<3312,-./&'::;;/0ZZCCPP77EE,,Z[<<II56$$Z^Z^Z^ffVW_`Z[%%XY$$fg$$((bb((22PP;<:;;<78:;67:;:;uu_`ccQRXYPQQRYZ^^FGccppCDGHFGHIZZ?@@A@AAAKK$%aa56JKOPLMGHIJNO
MNFHKL22*+)*uu,,7777$u./*+JKPP<=5634HIKL=>34@@IIMNEF77DEVWQR66AAMNQRPQ$$((((++GKHMaa^_DD;;<<7<::++56QQ//JJUVbbYZYZ//;<78<=CC33HI>?./BC[[@AY[AANNWXUVVW[^AA@@$$Y[VXVXY[Z[[^^_=>;<[^01
77AAIIcc__-.78()FFFF>?WWMM;;==Z[^_+,,-&'+,,-+,*+&'bbPQAASSLL_`@@MM((==AA$$KKBBKKZZJLZ[/0;<FG<=DE[^..$$NN%%22[[NPJJ77HHPP33;;MM$$;<+-99++--YY0012YYMMFF68ccuuEEKK;<GG4489*+$%..34)*34
RTZ^MO67$%89MN$%QRLM--JJ((22UU2201__ff//``WWffffUUFFFFFFppFFFFpp**AAYZCCAA56YYZ[EFUUDE//23((CCjj6877./4512Z^^_RT^^WX77aa2277AAxx`m^^bb``GH;<:;>?<=ABDExxxxPQNOQROP;<<=(;9:<=>?=>-<>?
;<^^VV77..=>DE$$*l[_[[*+FF$%<<RTRTaaWWZZ`aPP==VVNONN;=00YYRRRSRSLLHH;;;;//(($$<<QQ$$((%%KK$$::$$NO$$$$((77KLHI$$AA^^()99ff<<33%&SS>>FFNNFFUU<<$$57<<NNMMZZ::MM[_/0*+&')*()$%&&+-JJGG
22YYEEKKMMEFGHEFCDCDOOIIIICDCDGHEE$$``DD452323<<ff)*99[^FGZZ89;;FFKK+-HJGHdd==ZZ//II@@$$<<Z[JJ12/0((-.LLPP23^^KKBBBB[[PP22JJHHFGGHGHEFHIHI)*;<FF((::::((--AAQSaa88HH[[PP77::[[CCaa..
&'12LM()((EEKK$$$$77NOMNLMOP22OO22ccZZkkkk$$77NO$$ZZ$$__IMEF((KKAA$$$$+,+-+-@@UuMM<<<<01CDWWcc6756675656OOSSQQJJMMNO<=[_23./01/0-.AACC----==XX$$UUGHPPNONONOLMGH/0^`^__`XY>>;<9:789:
89<=:;--9:=>;<<=./-.23CDCDAAAAAAAAAAAAAA**AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA--RTKK=>>?NNQRMMPQQRFGFGHHGHFG)*/056,-34,-0145128945./6734)*67562377NOKK
;;DDEE>>--OO$$((AAYZEEKKaaTVTVZZRSQSRSUVTVTUKK((&'?@>?AB@A=>11HHTT--JJff$$Y[AAVXHHQQ$%uuuuuu--77MM..NN7711UUHHKKKKIIFFVVUUCC))$%$$$%CD$$^_AAAAYZ^_Z[>?XZaaZ[XYCD**<<OPmnOOmxLLmmmm,,
BBAAAAAAAAAAAAAAAAKK,-KK$%Y[[___56121201UUQS--aaMN7889&&%&%%$$56`aaa22PP%&)*VV)*126778/09901./$$,-WWNPQSBBOOBC^_$%`a$%:;_`6756457823563412RSVW12LPkk%%77SS..ijSSUUff4477DDIJGHKL$%$%
+,+,34NN77OOUUAB3423./12120156,-67+,/0/045BB??<<77AAJK*+,-./,-&'+,$%$$AAUW==KKII$$9934./)*)**+/04556cc<=-.Z[XY()YZYZSS++PPIJWW,-((FGFGGHHHFGFGOP77$$((01/0@@QRIKIJLMTTXYXZLNPPNOabbc
AAZ^AB[^++^_YZ&&Z[ABXZaa,-ddWX&'ZbbbXYaaYZY[Z[@A[^WY*+-.Z[[^@AZ^@AZ[AB_`^_-.XY)*Z^+,,-XYZZXYNPQR`a^_aaXY$$Z[$u23Z[PR[_8877AA55KKZZIIYZ+,XY;<^^Z[aa((UUppJJIJKKGHFGFGFGFGIJ:;:;<=9:<=
;<`aHIRUWXVWYZXYWXXYFF+x66CC((BC77BBRR$u45--67KKAAKLMNPQRSNOPPHH;;EEZ[YZUV=>:;9:>?VWWY?@[^89GGJKLMNONOLMJKLMOOJKLMZ[LL22__UUXYUWKKAA&&UUABFG55::TU*+)*KM$$cc77AAGHYZKLCCPPaa^_^_^_^_
WWAB=>?@<=>?@A))66ss00CCFH67:;PQ+,pppp%&$$`a^_PPPPWWHIffUVUUGHXXUVHHIJBC235645./012301./()HIJKGHGHHIKLbbZZffff$&uuDECDHIGHHIHIIJ<<[[,,ZZ<<GHUUIJJK$%$%$%$%$%$%$%$%$%IJFGJKCDABHIBCCD
GH89HIGH89FGDH78EFdd22??KLCC23LLPPNO==PRaaZZ..NN;;--^^YZXZXYUUccTTKK((uuuuuu((77UWLM77IJ--..AA--77)*()$$+,@A?@ABBCXZ22FFPPKM77/0.//0./-.11-.$$NOOQOPPQ77<<<<aajkYZjk$%TVZ[..88+,..UV
67WX99MMFGEFEFEFHHKLLMKLGGccbbaaMMppSS9:,-MN77__56+,,-67*+34/04501VVYZ[^UVPQRSTUQRSTUVQRSTRSQRTUPQQRQRCCaa==,-[^jkZZ-.GGXZGG__HHHHIIJJJJKKJJII@@IIHHHH)*((:;$%$%KK$$77WW*-QQCDGHOPPQ
EFMNOPKLFGBCABNNDELMPP45_`-.$uPR<<_`MNbc$$():;-.+,/0GHDEBC%&ABFG$$ABAB67()8977ZZKKaaaa$$NOOOOONOQQZZSS<<__JJ``NNaaAA
]==]

BN.CREATURE_LEVELS[1] = [==[
$$((FFBBJL77)*cc9N++EF==PPaaYYffFFFFKLLMKLMNAA33GHaaccPPRSVWTUZ[UUSS9:II99ZZ>?TTac$$--XYXYYZYZ*+@@..89:;KKBBAAOO``<<+,*+899:==;<:;3323KK67&'59:<--_`aa88>?:;hi887800/06745563401[[=>
=>>?>?=>OPWXVWcckk,-+,..+,,,,-IJGHJJGH:;:;==<=<==>;<VWSTKKTUWXSS+-)+>?UVWX44>?DFFF66ff<<ffffffffZZLL'(6745,-&'&'563444>>cc@@$%$%./--__JKHH./BC-.AB-.-.,-BCJK,-KKABDDCDIJ+,=>;<QQ6666
XX77..XXMNKKXX33FH:;kkkkaa<=$$=>TUSTTURSRSST<=$%ZZ(([[ccZ^^`??abbcbb67()YZSU24XYWXkk<=YYNOOPST13Z[^_[^YZZ[ZZZZQRXYUWFF;<-../-.-.-.cc56>?[^BCNN-.TUPPkkSS^`::((22<<)*5656786734?@HIGH
GHGHGHII/1::hiffII:<LLYZXYSTTUXYST..TTrsDE``TURT344567IJJKGHHIGHTT44ff56_`[_HH[[/023..2334342234YZ34PPCCVW)*--00ddaaHIIJ..XYVW>>FFGHJKCD,.ccccZ[HHDEEFFGJKHISTRSQRPQQRRS*+,,Z^*+*+,-
-.FG>><=>@35YZ+,HI22+,+,ST=>^_HI-.99$%ccbbaadd,-57..66OPAAAC;<--VWXY%%rraaFF8878ff<==><==>VWTURS9:&'..-.NORS++;<NP66KLddLMKLJK//33*+,,XZ<>SU/0FF;;99FFWX13.0@A?@56@A?@5677;<:;;<:;;<
:;NOQRPQOPPPWY`a`a[^UUZ[_``a`a=>++'.hh+,AA=>>?==,-;;;<=>;<<=//HHTUII--EFFGFGCD@ACDDEDECC[^UVAA,,66>>77//UULMKL>?:;67@AJK46-.??EE((FFUUMNPQSTccWYOOST)*+,,-*+())*,-*+-.())*CCCCCCCC34
3445//)*TTXYWYXYWXPQMNPQNOKLLMOPNOQRJJ44CCAAUVVXWXWXVWVW::uu>?=>@A<=./$%;<$%XY$%;<QQ./:;ll--%&&'^^/0341256./016723..<=GH23IJIJGH<>12LMMN??12NO23GH=>BC``OP34MNTULN__^^$$55ppII**ppII
UUUUKKUUUUUUKKPPNPUU==QRPQPR>>((NOLMOPMNNOMNLMCDBCCDBCCDBCJJTUTUTUSTRSRSCC23569:`a`a`axxZZ+u66``ssPQQR?@AB?@?@HH_```^_^_^_`a`a`b`a`a`a`a_`_`_`AA>?KK=>$&=?aaMMMMMMNN--PQFG::__ZZ[^^_
Z[;;FF[[kkWXAAUVSTWXHHaaaaLMSTWXWX>>UU--UVXYUVTUVWWXccbbaaVWVWXYWXUVUVWXZZXYZZ--QQHH__KKYY$$aaKKkk@@FFHHHHaa-.*+./aaCD12ABCD)*23BC*+1200AB01BC/0AAou77//aa22RR[[ZZ)*()88//bb44ff//VV
QQ999999PRSTaa;<''WXVXVW:;GHccJK11++-.RRSUYZRTff<<NOKLHHKK::cc++RR23ff1244IJVWHIFGFGCDEFCDEFDEDE))//YZWXUV)*+,)*+,<<[^HI__%%kk@AGGJKIJKMHIJKIJHIVWkkCC,,VVVVZZIIAAAAab//GHGHGHGH99WX
TU$$UUXYff/0011267-.45^_WWaaWXPRTU$%IJ&&12FGFGFGSUFGZZ::ffNNGH66aa<<aa67FFaa::AA>?HIIJJKjk()*+UUPPSTSTTUTU((FGHIIJak((,,>>23UU$$WWUUIIaaaa34JKUV33@@;;AA*+)*()$%QQFF''=>?@kkcc$%WY22
*+(),-9:<<:;8989UWDDCCZZ77FGUW(),-RRRSGIRS`a01QR--VVXZ56/1Y[78DEZZFFFF^^[[AA()^^22STTUUUTUUUDE:;DE,-/0+,/0./0178)**+:;9:-.;<-.GG$$24^^$%$%$%$%$%$%$%$%HHFGFGAA?A??LNKL^_LM44aa:;XZOQ
AANN<<79vv99$$YYACCE78786767ABCDEF/0Z[MONOMN9:%%<<''AA<</0./452312?@WW>?XYMMEFABIJQRKLBCNODE&&uuuuuu?@@AAAaaSTRSJK@ARTJK<u>>**ppCD77XY//bb@A@A?@__..=>8:AA9:<=:;AA^^()00ff9:ffKLLMUU
XYZ[BBW_W_AA[[FFSTAA7877;;DEEF56GGCD89$$$$ZZ9:89<=..66??__$%56EFCDEFFGFGCDGHDE66,,MM44YZ;<UU>>/00112OPOPOP12OPCDEFABY[[[XY78MMNNNNXYYZUVRSSTVWQRKK89FFNPRULMACppMNAAWXRR67ab22^_[[YZ
YZVW9:563467782356`bab`b`aab`a77+,()*+$%YZ58.00235//55*+SU$$$%$%--$%--$%$%$%$%$%--$%8899DE*,AAVW66+-AACCUVVWXYWYFF229900?@BC@ASSVV--aaKK$$HHFG23SV34FFFG./%&,-:;:;:;:;:;:;RSTU..)),-
795778WYQSWYUWSU?@;;YZWW/1cc>>--()*+,-+,TUWYQRUVSTVWXYRSRSkk33Z[[^EEXY44%%kk$%FF_`34aa`aaaaaaaaa_`aaaaabaa:;`a45GGZZWXUVVWWX//HIYY//[[BB**CC11LNSS@A$V=?,-786799123478())*56::892367
459901,-*++,**&'XX-.FF$%+u[[--bb/056OQ@AkkPP,,ZZWXXY@A=k?q>?FG<<MPLMNOMNKLQSWX()+,&'*+CECEFH$%56./?@78;<aa=>*+-.,-+,897889Z[XY[^[^^_Y[^`(*4512233445=>Z[GHHIGHNOLMKLMNMNLM<=78786767
5656./::::ZZYY?@?@@A@A((33:<TU./EF$$67-.$%STVWddkk-uUU1145780199``PQPQOPOPFF
]==]

BN.CREATURE_LEVELS[530] = [==[
degggg+-iinnklklefkkffklghgh$$kkaa++66kkkkkkkkegaaZZZZ,0ff,0mmkkffAAikkk+,,-+-jjaalmffffaaff66kkdd$khihi*+cddecdcddecddecd..hilmAAiiaaddii./ff()23aa&'kkbb$$$%kkrrrrkkkkkkkkPPUUkkhi
ffffmmddiiaacdkkjjjkjkjjNPeeeffgefffAAkkdd242334ddkkhhiiiiaakkhhmm*,ijaaiilmklklkkiijjaahikkkkhhAAiiAAkkkk$$01/0/1kk.//02423.0ccddiikljk13lmhhfggghhfghhhhhhfghhfgggfgaaababab,1``Nf
abaabcbc**UU^u&'UU//AC2334ghfgfgfffgfgfgghfgfgghghgh-.$$cddebccddeccbc,.kkaadeddccbbddcdddcdefdede_`jjii_`_`_`ef_`bc77cdhiiihiefefeffgeffgaakk*+-.+,-.*,ggAAaaefaaZZ,-KKnnkkffghdeik
cdefddcddeccffiidelldejkkk$$ffffadefkk55ff%%kk$$aaaakkaajjkkee....hhhheffgjk$%iiddiikkiikkjkijijjkjjbciikkkkii^^dfffdfffbeffff23ijkk35.0fgrrijjjhhkljk*+llkk,-,-ffcc//`aghkkffAAijkk
//aacdcdccfgghaaffcdde88iihhiihihihihhefbccdbcbccdklhiklkl,-hi0112)*afkkkkkkkkkkkkjkhh$$aaaaaaaaaaaaaaaaaakk--iikkkkiiii,.3544ijhhiiijijhiijii124556klklklklklkleeeejk__ef6666777777
777766776677AAaakkkkiiaaab+,AAaaAAkkhikkhihihiijddiijjjjfgnnjjiiiieenn``hhii55hhakaa$(mmkkkklmijjljkkkjkllkkijkk45-.``deefkkii[^bc[^kkccgg77aafghh--kkefAAaaaaffijjjkkjjijhiijijAAAA
XX23+,..--jjAAkkffccbbaaaaafkkjkfg34jkjjkkklAAff--bbaakk__,-efefefjkijkklljkjkjkhijkijkkii*,//(*hikkAAkkkkkkafaaY[efjk67aaSTSTaakkUUii`acf22kkjkhhhiijacaf::llAAklaakkkkghaa_`klkkkk
mmhikkhi((hiaahiaakkghllhighbccdaacd55()&&ccbcbcAAfghhhhdeeedede__02jk$$ddffab$$$$ij56jkccdeaakmiimmkkkkijijik`aabgiij/0-.aakkkkfhkk$$ffhhAAAA0134=?`akkhhhhAAgg$$$$$$kkhhhj()aa//lm
kllmklddffhhffnnkkuuKKaa$$aaaahhij45cd*,ghaaabeekkbbhh)**+iihihiiihihhff/0kkfgkkaakkaaffkk$$$$hhcdcdkkAAkkkkkkaakkff//^_KKKKiixx4400egaaaa`aaa`affXZffaaffjkbcaahhjjllkkjjijjjjjijkk
ddkkiikk$$((klnn66*+12ab_`ef7777&(^`_a((kkkk^_ee^`klkknnkk$$$$$$$$$$kkhidedejjdecddefh13aeffUU$$$$00$$aaYZ77kknnffddabaaccAAddij77ff::fgfghigh77jjbf88kwffffhhiiaaaaffaaijmnbcbckkef
fg..jjggfgfgfgaaUUaahikklmkkFF__kk%*gh35ggbbklkkeeeeefdeghkkkknncc00aaefkkkkjkjkff88AA22aannbbcdggafaacdijkk22aakkbbmnijeebbij,-//hi()hi$$)*UUaa`annkkiiccbcbcdeabcdcdbcbcdd77kkag55
ffjjfgiiddffbbAA$$kkAA$$$$$khhefkk77abAAmm,-cd,,ijhibciiklkkghhhUUffkkkk*+()iikkijaaghkkeeegcdefggee34..hhhhkkfggheeffhi12&'&&454534jj$$KKkkee''/101/000AAefkk56,-&'kkhihikkijhihh_a
__klklkkiijkkkaakkijmmaa/2kk+,::kk$$**kkaahhlnlnee--KKeeZZffhiaaff$uUVhikkhhgheekkkliikkjjii/7$%kkbcAAkkaaZZjjWWZ[/1/1hiAA((mmll()aa<<$$ijjkjkjkkkffKK$$kkkkccff-.--..AAaacdacaacdcd
ddklddddZZkkAA,-hihi./jkkkfg,-hihihiAA`abbbclmkk^aaakkcc$$$$ggjjjjjjjjjj''nnjjbbiighddij_`,-0134jjijab*+())*+,/0ff13uudeffabklafaaggkkghhhghghll$$--kkikhi77high$$hiijefiikkdekkkkab
kkdgkkijhikkkkjk23..-.iiiikkhhhhhhjkjjkkkkjkkkijaahhijkkij56454623-.45./kkghffefdehiklffbcbccdbbcdbcbccdcdghkkdgikkkikikkkdgkkikkkkkaaaauucdcdcdcdijkkfgij,-+-,-++$$ffZZ2kZZaa77abkk
AAjkiiijlmkkaaaalmklklkklmklkldede)*aaaakkkkkkjkkklnkkkkffjjaammij$$ii--iihiii12-.de&&&&&&afffffffbedeffaaaabccc$$%&)*ccbhagaibhaibieede,-_`hikkkkhicd)-,-,--.,-/1ffUVeebcbbab0134fg
klll^_ij?Chiggcciiccbcffkkjjjjkkkkhihhijhiiihiiikkiihiijiiijijhiiihihihijkijhikkkkhiii56344534$$4501aa+2FYWiff$$((kkaaffkkkkkkkkkkkkkkkkkkkkkkijkkffbb''ijghijeffgAAlllllllmeeaaabdg
kkaa((aaaaackkkk`aff%&ff$$ffcd$$lmddkkbchiijhikkff))ffkkkk./cdcdaaaaUVZ[aaaaijfgffcdde)+()llklkl$$22ffffffffffiiiiefkkkkffaaffaaaa33//--llfgffbc11iicdcdjk$$lu11kkabababababklabijij
klffffijhi`a`a`adeccddkkbc$$aaaakk'($$ff02kkcchhfgfgggfg//fffg)*)*4534kkffkkcdeekliikkaaghfg23kk&(aaaahiijiiijfg$%cc56Z[bbccjjkkbb--ghfgfgfgghhihiefijdeijjjcdaaDFgg22ll--/1ggkkhhkk
kkefaaefefccjkbc,-/0kkaaffkkkkZZ^_kmjklmjkjlkkllijlmklij_`01*+*+/0/0*+01hiddccef'(jjjj)**+'(gghihighghghkkiiaa((/1gh--abkkaaccffjjaaAAkk66AAhiiiAA5500/0gg
]==]

BN.CREATURE_LEVELS[571] = [==[
mmllkkuuppllkkkllnnpkkmnlnkknpnnnomnkk$%kkuupplmppqqqqxxqrnn$puutunoaafuuuuuqroolononnpsppnonnnnuuuuppppqrlmpqstppmmppuunnlllmlmlmlmlmlmppppmnmmttlluummmmuutulmlmnnuuuuuuuuuuuuuuuu
$$uuuuuu$$mnjkmnoojjuuvvnopv<<pqpqUsuurtrruu$ukkkkkkrrlmnollnononossssuukkuuopnomnsttututuuuppuuuurspskkpqkkuuoojjhhrsjkjkjkjkjkhhlljjpskkppmmuupqmmkklluuttnnppppoprrqrlmuuoppqkkkk
mmjkqrnnjjppnonolmlmlmijijijijuuijuulmjkuuuuuuuuklpqnnppgjkkkkpplmppkkuullmmjjjjuurr//uukktuuutuuukknononnuumnuuppppglkktuqqooootummuuoojjjjmmuuoouuuukktuqqrupqopiigggghhklpquutuss
ppuuuuuupquullllkkuuwwklklklnnuurrlluu$$tuiimmijppqrmmnnppjjlmlmlmlmnono00qs$$$$nnuunoqqnononononouuuuuuwwuuuupplmlm$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$$lmoonnkkpq$$
tuuu((uupquuuuuullru_juunonorsrstutuuukltutuuuuuqrijqruummqrllmmij(*ppppoutukkqqmntuuuuuklmmmmsskmnoqquuuukkjktutuuuuu[mZumnjjkluupppqtuiinopqklijkllmkkuummrsuunnuuppqrpqtuuummuupp
ppklmmlmlmijijnoijjkjkijiinoijjjjkchijijijijkkijijijijhhfgkknnnnqroopqnnnnnnnnnqnnpqpppqnnnnpqnnppopopopkkpqmnmmpqoooorrjj<<kkkk$$uuppllkkuuaumnjktuuuuuuunovvuuuuuuuurruuuuuuuurrpp
uuuulmlmlmrrllnnkkppnono,,pqllllkl$$llkkiijklmqruuuupplmuuqrklmnuusuuuuumnxxtutustttuunnkljjqqppklllllkknnuuklZ[uutukkkkkkllkkkkxxkkiiiklltuijpq$$lmjjjjpqjjkkqsppjksskknqttjkrsjk77
jkopkkkkqquuoomnrsrsssklimaaijiikklmijjjllqqrsrs$(rsqrqrrskknomnmnnonouuppkktuqrtutuuuxxuuuuuussststuukkklpqppppuukltuqrklsuppllpsjjkkllssmmkkuutursrslluukkkkrrsspsjjnnjkijootufkkl
klklklkllmuuuulliikl$$ssllrsppuuuustrsilkkkkrrnnppsspqklkl$(klklklklmnxxuumonoppklkkkkppuuoooooojjrsppmmqrqrqrqrqrqrjjkkuuuukkkkqruuqrqqrruukmppkkiipqpqpqqrqrkkkkkkakuummmm`mmmmmuu
opuuuu$%nouuuunnklkkjjjjkklluuoono*luuxxsstuuuuujjmmmmmnmnststsunnuullllxxtutulmklnnuussopuuxxxxxxxxxxnnuuikmnlmsslmlmlmooiifkuuuuuuuummmmmmuummqtghoommlmlnlnnn$$mmlluuststkkjkjkkk
jkjjopjkjkkkjkkkjjnoopppuuooppuuuurskkkllluujjkkjjpp--qrqr%%uunoppuuuuuututujjffmmuuuursllkkkkmmmmkkmmmmuullxxppllmmppllxxuuvv$$qqppuunpuwkpnpmpnpkkppnnuuturrsususutuijtussppijaakk
nnkkllppmmuummmmmmstmmppjjmmqqrropppijijkkkkuuuummmmnnvxnopqlmkkjkkljkqquupqstlmkmrruumspqmmklnnlmuuuuoouuuuuuuuopkkjkjkmmnnjjmmmmuuqqqrqruuuussqriipquukkkkklghuukkuuqqststuullkkpp
uuuupppsmmjkmmjlUuooqrqrtutulmoopppp$$uupqpppplmlmuukkllpqiippllllnnkkppuutummmnmmmnllklmmnnnnlltullijij$$ijklklkkkljjppuuklppmmmmuujjjjpppptuuuijijijijijijijww$$tuikkkjkjkppxxppjk
kkkkkkkkkljjlmlmootunolmstmmlmtutumnmntunotulmlmlmlmZuklkkuuuuuujjssrroouutuuuttuu/7pprsllnoqqasuukkjkjkjkuuklkkijoprsuu<<uuuuqrpquuqrqrmmllllnnrrrrrrqqooooookliijjvwvwopkltullxxkl
imopopop$(ppjkuukkrsrsqqjkpquuootuuututursnonostlmijnnuulluukkppopppkkkkmmuupprrrruu$%kkuujjlmuujkuuuukljklmlmlmklhhoonnmmllllkkuustuullppnonoopnoopopopopkknoopopoqii$$uuppjjffkkjj
uuprssqrnnkkppppnouursrsrsuulluunnjjllklkltuqrtuuuuuuunnmnuufhmmuumnlmuuuuuupqijijkl$$uuuuiissuukkmmnnuukpppuuuurskkllssoolljjllmnpqqrkknnppuutuuuuuuuuurtnnqqststststqqpqttllqrqqqr
uukkrsiiiijjjjtustaatuuuuuuu$ututuuunonononoopuuuummssmmuuttkkuuuustuukkuuuuttnouu--pquuuwppuullijnouukkmnnononottlmqrqrqrqrtulmlmlmlmlmllmnmnmn(($(notuuuppuursrskluukkjjjk$$llppxx
mm$%kmoukmkmkmppaakl$$klllkkllmmuunpkkuututurrijstttuustststststtutuststtuuuuutuuuuuuupqoouuuu$uuuuututuuulmuukkkk--kkkkkknnppmnlllljkjjffssmmkkffoonnkkpq$$kklnpqmmgllmkkuuqqrruuoo
uuopuuuuppuunnjkkkuujjuuppuurrssmmkkppnottmmrtttkkZ[kkpq((iiikkkpppsnnkktumniiuuoo11((jjuuuuststrsststopnnuuuuuuijuuijkkkkkknnuumnppffmmuummuuhimmmmghbifgtujjjjjjjpjjiitttttuppmmll
oppqoppqpquukkppuuijiimnpplmklklooKKrrnnnnpqpqnnuuuuuuuulltttuppppootuuujjkkkkuukluumntukkuulonnqqnnrrmmmmppuuppuuppuummuummuummppuuppjjppikppkkssuuefuupp=k?p?q()ppkkmnnonnruturrqq
ppllnnllllppikppppppppcjppkkcjuuiiijkkppkkpskkmmmmllpplmjkjkjkikkpuukkklijijlljkklklklkljjklijijkkklkkijpqopnojkjjhhii1212BC56^_nonostrsuullnouumnppllrruuuuuuuuxxuussjjklqrrrpppqrr
]==]
