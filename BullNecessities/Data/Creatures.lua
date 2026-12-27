-- Where the creatures of the open world stand: name, one sign for its type and rank, then five for each group of them (x, y, how many). Made by a script from AzerothCore's database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0).

local _, BN = ...

BN.CREATURES = {}
BN.CREATURE_ABC = [==[#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[^_`abcdefghijklmnopqrstuvwxyz{}]==]
BN.CREATURE_CELL = 4
BN.CREATURE_LOW = { [0] = { -15500, -7500 }, [1] = { -12500, -9500 }, [530] = { -6000, -14700 }, [571] = { -1500, -7600 } }

BN.CREATURES[0] = [==[
7:XT|T;)0D$;01J$:C.P$;j.U$;n0d$:Y1$$:Q25$
A tormented voice|F9s1t$
Aaron|F4G8-$
Abigail Shiel|AUK9+$
Acolyte Porena|F5U;;$
Adair Gilroy|F5p:^$
Adam|F639n$
Addled Leper|F@C:7)
Adolescent Whelp|-1*1)%0p0z%0k11$0{1:$1,0q$
Adrian Bartlett|FT08_$
Advisor Sevel|F-L/7$
Aedis Brom|F6W9G$
Akubar the Seer|J-a/q%.4.}%-z0J%.9/1$.+/7$
Alina|FNd8u$
Alyssa Blaye|FSr9P$
Ambassador Infernus|8<x/H$
Amy Davenport|F4e2'$
Ana'thek the Cruel|F)q6V$
Anathemus|>:l0e$
Andi|F5v:5$
Andorhal Tower Four|URl3k$
Andorhal Tower One|URi4X$
Andorhal Tower Three|USJ4*$
Andorhal Tower Two|US54?$
Andrea Halloran|FDW66$
Andrew Hartwell|FSw9D$
Angus|F=z7e$
Antonio Perelli|F3a4z$
Anvilrage Enforcer|F:35K'9x5l&:[5l&:)5^%:C5l%:J5[%9q5e$:(5B$9q5H$:$5L$:M5h$
Anvilrage Taskmaster|F:35K):B5i':K5`&9s5e%:(5B$:Z5l$
Apothecary Berard|FMw<}$
Apothecary Jorell|FJY/c$
Apothecary Katrina|FSF9+$
Apothecary Keever|FS%9A$
Apothecary Lycanus|FSH9A$
Apothecary Vallia|FSD8u$
Apprentice Darius|F/I2X$
Apprentice Honeywell|FLd6d$
Apprentice Soren|F<x9u$
Araga|,NK7I$OL8.$Nf8)$
Araj the Summoner|BRz3z$
Archmage Allistarj|3/1.I$
Archmage Ataeric|FN_:S$
Archmage Gaiman|F6*9Q$
Ardo Dirtpaw|F5y2k$
Argent Dawn Infantry|FVc,t'Vp,n%
Argent Rider|GUc);%
Argent Sentry|GUR)4-U[):&U>)9&U^))%UE)-%UN)>$Ue)5$UO({$
Argus Shadow Mage|FR46=$RD6e$Qa5q$P{5L$Q05U$Pz5f$Po5z$Pq5_$Qp6)$
Art Peshkov|F7,<)$
Ashley Bridenbecker|F4T9*$
Ashmane Boar|(/</8$/+/8$/9.k$/3.t$.e//$
Atal'ai Priest|F1Y,y%1m,c%1O-&$1Y,g$1[-7$1V-,$
Avarus Kharag|F>j3t$
Axtroz|.E1-W$
Balgaras the Foul|FFc/q$
Banalash|F18/*$
Barnabus|,;,/^$:k//$;-.K$
Baron Vardus|FRE6e$
Bart Tidewater|FD@6+$
Bayne|6V@;l$
Bellygrub|(4^2r$
Benjamin Elgueta|F7-</$
Benny Blaanco|F3);y$
Berserk Trogg|F?%-;%>w-+$>{,y$>p-?$
Bhag'thera|(,F5Z$
Big Samras|,Mg3P$
Billy|F649n$
Binny Springblade|FAx59$
Bjarn|,>U5^$>U4`$>U5-$>T6&$
Black Bear|(Bm4;$
Black Bear Patriarch|(?x,s%@2-%%@A-#%@*-;%@Q-_$@T-i$@g-W$@N-T$@-,R$>{/`$@j.%$@r-x$@E-;$@,,_$@z.%$?z,c$@W.&$@I,u$
Black Broodling|-9S0k%9+/v$9G05$8T0$$9C0?$7Y0P$880%$9508$8v/u$95/w$8I0$$9=0N$8Z0,$
Black Dragon Whelp|-3`1V&4*1X%3Q/g%3V1u%3L0<%3V0(%3R0Q$3^0M$572D$4)2/$560}$4*2D$4}10$3R1g$3N0q$4)1k$5K16$3L11$3X21$5?17$3X07$3q1b$3v1k$3J0($3_1e$3L0g$3X0^$
Black Dragonspawn|-7`2o%8y0%%7q/n$9M0W$8&/r$9&03$8p0=$9S0J$7}/f$8'0%$9-0=$810%$7M2c$9X0@$9N0>$7N2s$7W1:$9V0b$
Black Drake|-8}/t$830)$8o02$
Black Ooze|UFo2)*Fz1x'F{1V%G$2+$F^2.$FZ0R$Fz0Z$EJ/d$E04E$Ej05$Fp1d$Ds/O$F=0R$EJ0O$E'/_$EL/x$Fh1Z$Dp4b$D;4P$F#/w$FN0P$E?/U$EH0=$EB3s$F`0<$F}1g$
Black Ravager|(0J6-%2$5j$1l5P$056Z$1e5I$2-5g$1Y5>$1z5X$
Black Ravager Mastiff|(1k5[%2$5m$1[5P$0@6i$1M5A$
Black Skeletal Horse|AUI96$
Black Slayer|(.`/H%/@.l$/6/5$
Black Slime|UD./J&Bh/x%Bq0*$C509$C40R$C00H$DB/P$C60c$C}0b$Ck02$Bj0l$CE09$Cd0j$Cc0W$D}0w$D^0g$CP06$C:0p$Ci0M$Bf0R$Cl/z$
Black Stallion|(Dc69$
Black Widow Hatchling|(0i4((0X8<(0Z7{&0o8D&0k8[&1#8E%1G82%0I8#%0f4F%1#85%1%8Y%0J7m%1a87%0P8;$0b8G$1W81$1*8-$0_4P$0J4c$0N49$1W8>$0t8;$0j81$0k4W$064N$108Q$1i8>$1a8,$0s8*$1:89$1*8#$1A8S$1i7}$
Black Wyrmkin|-7Y1.'7`2f&9R0Q&8+/r%8{02%7y/x$9+0.$8:/w$8o04$
Blackrock Battlemaster|F9246*9.4.$
Blackrock Champion|F6%2,*662%'6A1{&6C1b&6=23&6/1t%6&1y$6J1u$
Blackrock Drake|.9M5,$9d55$
Blackrock Gladiator|F4D/V'
Blackrock Grunt|F4t00)3;/1'4}1I'4l/}%3I/=%3?/7$4z/}$3//($3J/M$3Y/-$
Blackrock Hunter|F4D/V*
Blackrock Outrunner|F3s/('33/+'4k1T&4v0-%3B/E%3X/F%3N/T%3^/5%5r1,$3_/'$5w16$4)/y$4{1M$4./q$4(/3$3I/:$5#1C$5)1'$4k/{$4z/{$
Blackrock Renegade|F3t/+'3{0/%5v11%3n.}$611,$4%.w$6#0r$
Blackrock Scout|F4[/t)4&0$%4//r$
Blackrock Sentry|F4D/a,4[/y)4:/W&4I/T&45/i&4M/g%4^/g%3x0$$4(0)$
Blackrock Shadowcaster|F4F/Y-4C/i&4=/S%49/[$48/v$
Blackrock Slayer|F8*2u(9+3x'9641'7{4+%8)3;%8$4=%8%3G$
Blackrock Soldier|F883n&7{4%&8'2w%7i3N$7u3l$7t3L$
Blackrock Sorcerer|F8/3,%7`3A%8'3;$7z3t$8(3G$9943$9#3z$7s3n$8)2y$
Blackrock Summoner|F6315&6*2,&652.%6=1^%6)29$6G1r$4r0+$621y$6<1v$5q1/$3G/;$5}2#$
Blackrock Tracker|F681Z(6)1I%6B1Z$601S$681v$6027$6E1q$6@20$6>2$$
Blackrock Warlock|F9H6,(9*42'8z3}%8&2x%934-$9/4=$943w$7[3B$
Blackrock Worg|(7o3M%8&4@$7o3o$8(2u$8,3>$
Blackwater Deckhand|FI*2L%I02[$
Blazing Elemental|7;h3f%;a4P$:K3b$;q3X$<04l$;Y4A$
Bleeding Horror|ATn7=&Ti7)&TU7,%T_7?$TT7G$Tp6w$Tj6o$
Blighted Horror|7V/,E%V&,P$W5*;$WK*@$W@*7$V+,X$V3,Q$
Blighted Surge|7Sr+1%T,+7$T0+D$Se+3$T'+T$Sp+M$T$+,$Sd+F$
Blighted Zombie|ATP3b+TC3r(TQ3s%T>3c%TG3Z$TG3}$T83W$T.3z$T$3q$T/3l$
Blighthound|)TB/3%
Blixrez Goodstitch|F%w9O$
Bliztik|F0^9=$
Bloodsail Deckhand|F$[8V*$E9)($R9='
Bloodsail Elder Magus|F(f8n)$U9>&$_8Q%$M9(%$Z8^$
Bloodsail Mage|F&s9Y&'09g$&h9D$'39t$'@9x$&R8l$
Bloodsail Raider|F&s9[&&L8f$&C8Z$&l9R$&K8S$&^8g$
Bloodsail Sea Dog|F$H9(($U9=((f8q%
Bloodsail Swabby|F$[8X($O9<$$N9*$
Bloodsail Swashbuckler|F%89g)(j:6'$t8M$(v:H$%z8[$(S:9$%B9O$%P9#$$e91$%c8n$
Bloodsail Warlock|F%P97)%@9a'(j:L&$c95%(f:4%(v:3$$p8R$(n:C$
Bloodscalp Axe Thrower|F-G8N',u9>&,}9C$-98S$-D8B$
Bloodscalp Beastmaster|F.=:Q$.6:&$-w:L$.%:)$-w9Z$-a9p$
Bloodscalp Berserker|F.-:<)-p;$'.6:/&.6:M%-{:H%-y:q$-g;,$
Bloodscalp Headhunter|F.$:G(.7:B'.(:3'.):f%./:O$-`:{$-t:{$.::N$.5:,$
Bloodscalp Hunter|F.49v(-h9v'./:)%-p:E$-d:=$-h:U$-w9o$-{:K$-q:O$-m:3$
Bloodscalp Mystic|F.0:$*-t9r(-j:E'-p:+&-g9o%.:9r%-c:9%-y9^%-x:($-a9s$-b:R$
Bloodscalp Scavenger|F-k8w&-v8v$-U8u$-^8[$-f8b$-_8n$
Bloodscalp Scout|F-j:.)-m:H(-{:,'.19v'-a:&%-n9x%.69}$.%9{$-e:V$-b:9$-t9Y$
Bloodscalp Shaman|F,y98)--9*$,k9.$,z9'$-;9+$
Bloodscalp Tiger|(.<:Q$-x9Z$.&:)$-a9q$-x:L$.6:&$
Bloodscalp Warrior|F-#96$,b96$-[8T$-;8J$-S8G$
Bloodscalp Witch Doctor|F-g:o'.1:8'-q:{&.&:0%.>:C%-w;,$-V:t$-J:n$
Bloodshot|(U^2H$
Bloodsnout Worg|(M^;y&Ma<1&M:<:&M'<0%MS;s$MD<@$MK<Z$MJ;x$MA<J$M:;p$MB<j$ME;S$Ms<1$M[<R$MY<B$
Blue Mechanostrider|P?Q6U$
Blue Skeletal Horse|AUG98$
Bluegill Forager|FEv4:$Ed4V$Ew5Y$F15N$Ek45$
Bluegill Muckdweller|FF+5='F@5w%F'4>%FL5k$F+4n$Em4L$F04S$E{4Z$F14g$FS5r$FL5H$FL59$F<4`$FC5_$F<5l$F$4N$Er4V$Ez4g$
Bluegill Murloc|FEp5F*Ef5W'EZ5_%Eo5g%Eg4}%Ev5#%Ec4i$El5u$El55$Ec5l$Ef5-$Ek4r$
Bluegill Oracle|FFR5<%
Bluegill Puddlejumper|FE{5Y'Eo5'&F75^%F)5f%Ec5X$F+6$$Ev5G$F25t$Eu5}$F;5H$F25P$E}5s$
Bluegill Raider|FCk5j*CA6+(CY6,'Cw5e&CM63%GZ41%Gw3f%CH6#$C@5u$Cf6#$Cv5W$GX4i$GY4C$Gk3k$H53N$GY4%$GR4[$GN4,$Gq3u$H'3[$GQ4p$G`3s$GM4L$GP4<$G{3P$GG4x$
Bluegill Warrior|FFT5;&F55W%G=5Q$F)4`$FC4y$Fm5X$G/5b$Fx5f$G855$G>5.$Fb5n$G>5C$Fi5e$G35V$FC5T$
Bo|F498`$
Bombus Finespindle|FAR5E$
Bone Chewer|A1W8i&1a8v&1}8d$2*94$1g8b$1}8v$1{9>$
Bonepicker|(.4/U%.d/X$.R/a$.h0K$
Booty Bay Bruiser|F%z9Y9&(9M+&I9n(&D9T(%{9g'&59G&&S9:&&)9j%<v;t%%t9S$&69Q$
Borelgore|(WO,)$
Boss Galgosh|J>o->$
Boss Tho'grun|F:g1P$
Boulderfist Brute|FIY0H(I30<&IM0@%I_08%IM0G$I=0;$Ic0U$IP0i$IH0Q$Ij0O$II0^$I=0j$I60`$
Boulderfist Enforcer|FKS2N+K`2Y'K_2I&K[2?$
Boulderfist Lord|FI}3{'J#3q%J23p%J#3f$
Boulderfist Magus|FIV0E$I50B$IO0N$IB0=$IW0a$IG0I$IB0W$Ih0?$I-0:$
Boulderfist Mauler|FJ-3X&J/3K%I}4($Ix3d$J,3k$JC3B$
Boulderfist Ogre|FKd2(%Kv2L%KY24%KJ2/%KP2#$KG2>$Kq2W$Ko25$KD2_$KF2M$K<2C$Ke2=$KU2`$
Boulderfist Shaman|FJ(3c(Iz3k%Iy4&%J33d$J93p$J-3w$
Boulderheart|@3v.C$
Boyle|AS59;$
Brack|J1D>2$
Bradford Bridenbecker|F4T9*$
Brain Eater|A1w8i(1z9$(1Z8d%1t9,$2&8e$2&9.$1a8Y$
Brandon|F6_:-$
Brawler|F=T/w$
Bro'kin|FQ87N$
Broken Exile|F2@0?+
Broken Tooth|,<V/1$=&.3$<v.3$=U.Y$
Brother Malach|FS{9F$
Brown Horse|(Db6;$484C$Lk6V$
Brown Ram|(?A4K$
Brown Skeletal Horse|AUJ98$
Brutus|7$[8^$
Burly Rockjaw Trogg|F=99c0<}9/(=*:6'<u8y&=?:Q&<i9@&=':K&=):%&=79p%=7:*%=6:F%<n:4%=29W$<u94$=;9y$=4:9$<}:Z$<s9T$<l:J$=<:c$<j:Z$=%9@$<u:C$<e:B$=+9k$=09#$=J:S$<W:)$
Burning Exile|7LZ36(LR3+%LY3B%LK3>%Ld3>$Le30$LI3/$
Buzzard|(;g-w$;M.p$:n.>$;=.t$;a.&$:[.p$
Caer Darrow Cannoneer|ARF1,%RL0z$
Caged Dwarf Male|FS%9D$
Caged Human Female|FS%9B%
Caged Human Male|FS%9C%
Caitlin Grassman|FD@5l$
Caledra Dawnbreeze|F6k9B$
Camerick Jongleur|FD>6'$
Cameron|F4G8-$
Candace Thomas|F7,<'$
Cannibal Ghoul|AWU08&X..(%W3-s%WM/7%WM0/$Ws-T$WG.#$W-/<$W`.'$W<.b$XL/[$Wi-G$WR.a$W?0($WC.-$WG/@$WY/#$X;-U$W?.P$X#-M$Wa.7$X:/^$WG-M$Ws/+$WK0R$X4-@$
Captain Armando Ossex|GO47[$
Captain Beld|F>62Q$
Captain Dargol|AWa:0$
Captain Halyndor|AG*5E$
Captain Ironhill|FK>4r$
Captain Keelhaul|F$[9=$
Captain Melrache|FWj6d$
Captain O'Neal|F6.9O$
Captain Perrine|FT/:C$
Captain Stillwater|F$^8_$
Captain Vachon|FU/6l$
Captured Crocolisk|(2f.'$
Captured Farmer|FO%5Z&
Captured Hakkari Zealot|G-F;r$
Captured Jaguar|(2d-e$
Captured Leper Gnome|F?I7$$
Captured Tarantula|(2`-t$
Caretaker Alaric|FJW2s$
Caretaker Caice|FSp<e$
Caretaker Nevlin|FJX2p$
Caretaker Smithers|FM%6`$
Caretaker Weston|FJS2r$
Carlo Aurelius|FNv3l$
Carrion Devourer|(Wk*s&VT.P%W%,4%Vf.T$VH*D$VS*a$WF)o$W@+<$W@*S$W)+.$Vj,B$Vu.X$Vv.1$WQ*f$Wr*Q$V8*G$VS,R$Vv,z$Vi*N$WK+@$WJ+($X,+B$VT+3$WZ+*$V;+`$Vw,d$Vl-0$Wj,d$WE,,$Ws+N$Vo-<$Vw){$V{+u$WI+X$V,*C$Vz/T$W4*P$Wm0,$Wc0&$VV*3$
Carrion Grub|(S}0/%Up+J%TA0:%Tc-W%T',+%Uf,(%S},{$V3,($Tc)K$S{/O$S1-5$Sn-d$TN/T$U%*S$TD.E$Uv+{$UV1#$TY*S$TG)k$UB*Z$U2.S$U@*h$SO+?$U6,J$T{/{$UM,%$TU**$Tj)=$T$,Z$T),J$S8/B$VK1K$T},^$UG,i$Sf.@$Tq*W$Sh..$U@+W$U'-U$Sc-B$U6*?$Rl/@$T706$T$/a$Te.i$SW+%$T10`$TX*n$To-C$U[*j$UP)j$TT-7$TI,u$TE.&$T7*/$TT/g$SU.a$Us,M$Th/m$Ta/:$
Carrion Lurker|(U_3D%U/4#$UQ3k$Tx3l$V=3P$V*38$U73t$S`34$U.3m$UY3P$Tp3d$U83c$Ty4$$TM37$UH3R$T#4,$Tk46$Uv3:$Sb3T$SI3A$Se3m$Th3l$Se4#$T_4L$ST3Q$SB39$So3T$U@3Z$Ul3/$UR4#$
Carrion Recluse|(1899%1I9($1G9D$1T8r$1)9%$
Carrion Vulture|(SQ5S$T05o$
Cavalier Durgen|FV`2g$
Cave Stalker|(D41H&D<1_&D'1N%D>1@%Cy1`%D11m%D111$D)18$D#1A$
Cave Yeti|FN87.(N57M'NF7>&NQ7B%N?7%$N/76$N<7<$N^7:$
Caverndeep Invader|F@s:E%@C:t$
Caverndeep Looter|G@Y:d$A':6$@G:l$A*:M$
Caverndeep Pillager|F@C:k$@U:S$@r:D$
Cedric Stumpel|FS98h$
Chatter|,510d&4n0X&4y0L$530Y$5@0Z$4{0r$4a09$5.0J$4f0C$4^0T$
Chestnut Mare|(464?$Da61$Lm6X$
Chieftain Nek'rosh|FD^0v$
Chloe Curthas|FSy9B$
Chok'sul|GAQ,G$
Christoph Faral|F6V9G$
Christopher Hewen|F0n;a$
Chucky "Ten Thumbs"|A(:7C$
Citizen Wilkes|FMh8D$
Clack the Reaver|,.i/9%.X/d%/-/N$.i.}$.T03$.`/3$/(/Z$.c0&$.g/[$.a/r$.d/G$.w/Y$.g09$.i/,$/2/W$
Clara Charles|F4c9?$
Clerk Horrace Whitesteed|FMX8_$
Cliff Lurker|(>q.4%>N.l%?G-f%>O/$$>w-f$>8-v$?Z-O$?O-V$>9.+$?S-B$>I.a$?W-3$>4.?$?Z-)$
Clunk|P;P54$
Clyde Ranthal|F3h.B$
Cold Eye Basilisk|(*48%%*l8{%*180$*J7r$*C9G$*P9N$*S82$*h94$*B9W$*09W$*Y9F$*I7c$*c9>$*99O$*&8($*:7u$*@8$$
Coldridge Mountaineer|F=@8_(=B9:'=N9E&=b9G&@M3N$=88z$
Coldwraith|AUt(X'
Colonel Kurzen|F.n5T$
Commander Amaren|FKL10$
Commander Felstrom|E1a9W'1X9G&1T9R$1X99$1N9=$
Condemned Acolyte|BKL9S%KN9`%
Condemned Cleric|BK<9l&K0:0$
Condemned Monk|BKM9t%K?:-$K-:,$
Coral Shark|)/>,a$
Corrupt Minor Manifestation of Water|7P9=M$
Corrupt Water Spirit|7P6=S+
Cowardly Crosby|F%A9d$
Coyote|(2R<k%2B;E%1>;m%2U=8%2>:{$37;,$2g=*$2p;>$3B;)$3?:w$2N;K$2y:e$2V:h$2G==$2L;%$1c:k$1R=C$1v:^$3.;6$25<d$3><2$1n:t$3)<f$2o;&$2F:f$2F;n$1k;V$2x<x$2V<1$1e=m$2$<g$3P:x$3Y;$$2o;V$2E<u$1Q:^$2F<T$2T;<$2:<<$1[;G$
Coyote Packleader|(2;=V%2B=>$2U<v$1S:a$1u=8$2,==$2{<:$2T<e$1O=D$1f=F$1v:t$3/<j$23:c$1`=[$1k=o$2`=2$3B<1$2i:e$2#;d$1v=p$
Cracked Skull Soldier|AW+:['W#;2%WL;.%Vz:h%W-:f$WJ:_$W);#$Vu;>$W9;C$Vx:T$W0;=$W7:Z$W+:A$WR:r$W8;2$WB:t$WB;$$WS:e$
Crag Boar|(>$6}'>l7@'>28A&=t7,&?@7(&>=6m%>$7{%??6Q%>76{%>J6y%>Q6W%>G7R%=p7C%=g7P%>d7O$>'7*$>L7x$>V7_$?06=$>770$>M78$>U8U$?969$>a8Y$>Z7t$>96L$>K8R$>T63$>c7%$=h76$>L8d$>J8/$?$9+$?36H$?>6^$=b7o$?J6b$>b8p$>16Y$?+78$>'6h$>G6[$>u6U$>D7h$>.77$>07{$?'67$>I8=$=v7O$>Y9'$>y97$>^71$
Crag Coyote|(<F.p'<$.S&<L/#%<..s%<>.x$=M.X$<K.`$;p.[$<Y/+$;y.{$=/.b$=:.X$<-.=$<^.p$;u.j$=Y._$=@.c$=/.Q$<%/+$<7/,$<a.{$
Craig Hewitt|FNU5i$
Cranky Benj|,R87U$
Crazk Sparks|F&&9M$
Creepthess|,L[7n$
Cresting Exile|7LY.}*La/0&LR/.%LR.t$Lf.s$
Crimson Bodyguard|GW&+Y'
Crimson Courier|GW&+Y$
Crimson Ooze|UF}1}+
Crimson Whelp|-ES/X'E//1&E_/b%EK/H%F&/l%F8/q%F>/y%E>/5$EG/9$EA.}$E%.}$Ed/u$F2/d$Ej/d$Dx/-$E@/J$
Crushridge Brute|FPr6D(Q#6c&PK6J%Q56f%QR6e%Pi6J$Pt6O$Pi6@$Q^7.$P:6a$P.6^$Q:6K$QZ6w$QC6h$PH6V$P?6R$P)6n$P66K$P56n$QJ6t$QJ7%$
Crushridge Enforcer|FP[7B&P47D$PG7>$PF7N$Pa7b$PV7O$P?7E$P-7N$P>7X$Pb7Q$PX7X$
Crushridge Mage|FP{7@$Pm6t$P`7J$Q27M$Q278$Pg7+$Pi7@$Pr7.$
Crushridge Mauler|FPm6q&P^7(&Pr7C%Pj7.%P}77$Pc78$Q17E$Q'7A$Q)7N$
Crushridge Ogre|FPs6B(PI63'Q,6@&QH6N&Q;6Y&QW6T%PF6_%P)6x%Q&6X%Pm6K$Q#64$Q16L$Q;6C$QT7&$P>6M$QC7&$Oy6q$P/6T$P'6Z$PO6B$Qf6x$Q`77$Q36o$QE6:$QI6o$PO6S$Q<6w$Q06-$Pg6=$QT6o$Ov6g$P+6h$
Crushridge Plunderer|FPG7V%
Crushridge Warmonger|FPJ7`5P87L&PV7c$PM7=$P77W$PF7H$Pb7X$
Crypt Horror|AW41'(Vu13%Vw*^%WQ0_%WB0p$W80m$
Crypt Slayer|AUs-k%V9-j%Vc(w%WL0d%Vz1/$W90n$V?-M$Vr(u$
Crypt Stalker|AWJ0>'Vw17%WS0P%W(1%%WH0W$
Crypt Walker|AWC0c'W<0r$WS0K$X7/P$W31*$WE0.$W*1.$X*.q$
Crystal Spine Basilisk|(-0:0&-::1%-*9_%./5b$.X62$-2:I$-9:?$.Q5v$.'5j$--9p$.W6%$.75k$.?5r$
Cursed Atal'ai|F1h,m&1Z-0&1N-#$
Cursed Darkhound|2Uu7[&Si:4&Vy8F%Uy;$%Vl83%T:9}%Vs7E%TD;W%TT:G%Ti9K%TI6P%T76`%T[;;%T#7>%Tb;b%V-;W%UY:r%T+7$%Uh:l%Up;/%TU9T%T=9j%Ue7X$To9X$TP:k$Tx9J$W>81$T`7U$W<7-$V57X$Te;/$Vp7s$U)7U$Se6w$UK70$TU9H$TL:c$V);C$Tw;d$W78)$Si6M$Tz;I$W87r$Uv;O$Vy7)$TJ;'$Sw:B$Sd7>$T1;R$VN7_$W/6u$WG7t$WO7V$Tk:?$T#6`$TP6x$TE7'$WG7`$V#7>$Te:N$
Cursed Justicar|BK:9w%K+9l$K*:($
Cursed Lost One|F2J.>$2X-t$2j.-$2V.+$2m-s$2[-`$3&-f$2r-h$
Cursed Mage|AW<0)%WJ01%WR/)$WG-,$W/.<$X,-1$X:-}$W8-{$W.-i$X*-f$WF.W$Wt.X$XB/A$Wc/L$X*-S$Vz-C$WW./$W^.s$Wr.)$Wo.E$WG.}$
Cursed Marine|AG(5L5FY5U)G'5W$
Cursed Paladin|BKO9b&KS9P%K.:/$KR9t$K<9X$
Cursed Sailor|AFV5V0G)5I$
Cylina Darkheart|F4/8=$
Dabyrie Laborer|FKw030L'0<(Kx0%(L30+&
Dabyrie Militia|FKt0$%L*0D%L30$%L+03$Kr0=$Kj0/$
Daggerspine Raider|FHf3Q*Hs3_(He3g'Hr3L'HP3R&Hu3q&HQ3b&Hl3>&Hf3t%HI38%HS3;%HZ3D$HZ4,$HO3}$Hb38$
Daggerspine Screamer|FKO5T&K&5V%Jx5E$K=5;$K05=$Jy5:$K?5E$KE5s$K;5m$
Daggerspine Shorehunter|FKe6%%Ky6)%L36W%L=6H%Kl5t$L06+$K[5n$KL5{$Kk6:$L/6:$L.6K$KU6*$L%6C$
Daggerspine Shorestalker|FK,5@'Jv59&KM5g&KJ5O%K@5<%KT5d$K45Q$KW5r$K>5H$
Daggerspine Siren|FL36%&L%6*%L465%LI6B%Kr5{%K65e$L>6>$Kw69$Ke5r$KN60$Kq62$Kc61$L;6O$
Daggerspine Sorceress|FHs3d&Hs3O&HQ3Y%HR3G$He3}$
Dakk Blunderblast|F@'/q$
Dalaran Apprentice|FN{<.*Nb;x&O5;s%N@;l%NP;u%N9<6%N0;k%O,<-$Nq<)$Ni;D$N:;z$Nh;Q$NG;W$N@;M$Nr;z$NI<7$NN<)$NR;A$Ni;i$N6<,$NS;j$N-;{$
Dalaran Conjuror|FNd:V(NT:R&Nn:W$
Dalaran Mage|FNl;$)NM:{(Nk:m%NF:[%NV:w$N_;7$N;:g$N7:Y$NN;3$N(:b$
Dalaran Miner|FNj:^$
Dalaran Protector|FNQ:x'NU;0'Nm:y&Nk;1&Nw;Q%Nf:o$OJ;A$Nd;;$N?:Y$O+;D$NF;8$NJ:g$OJ;U$O<;N$Ni:d$NX:o$Ns:c$ND;Q$
Dalaran Shield Guard|FNr9,(Nr8q&O.9@%N^8r%NU8y$Ne9&$Nr99$P+8i$
Dalaran Spellscribe|JNe:Q$
Dalaran Summoner|FO>9''O:9=%P)8i%P:8l%P48x%O59&$O.9A$O.9_$O;9Y$PH8s$O99P$Ou8o$PD8}$
Dalaran Theurgist|FNq9)&Ni8q%P*8g%O29%$
Dalaran Warder|FNf:T)Nl:Z$Na:^$NU:Q$
Dalaran Watcher|FM`:[*O5:M(Mt:^%O':O%Md:{%MT;6%MZ:P$O<:@$O+:A$MT;I$MF:b$Nv:W$Mm:t$MC;*$O):4$MH:l$MH:z$Mf:l$O3::$Nc:F$Np:F$
Dalaran Wizard|FO+:P+Mb:['NT:T&O8:O%Oj:8%Me:E%MU:@$Ms:K$O-:B$OX:@$O<:>$Ol:D$M}:W$Mg:8$MS:4$Mr:B$MX;8$
Dalaran Worker|FO<9C%P68u$O39I$OD9c$O@9R$O@96$O39Y$P>94$ON8x$
Dalin Forgewright|FLy<I$
Damned Soul|A/a2r%//2/%/R2r$/=2@$/62:$/C2($/G2v$/,1}$/72H$
Dana|F4G8.$
Dane Winslow|F5`7f$
Daniel Kramer|F7.<'$
Daniel Ulfman|ATZ<6$
Danielle Zipstitch|F1,4p$
Dannie Fizzwizzle|F?$6l$
Dark Adept|FW**l'Ul-[%V)-g%VG)+$V1-y$Ur-P$VK(_$V^(y$V1-N$VZ(a$
Dark Caster|ATr+X&T^+T%Tj+d$Tv+?$Tw+N$
Dark Iron Bombardier|FHX0r$HW0i$
Dark Iron Demolitionist|FFr/v&GL1e&Fc/r%Gi1Z%G%0/$
Dark Iron Dwarf|FGX1R)G)00'F[/q&GW1J$Fy02$Gc1_$
Dark Iron Geologist|F;03D(<=3$&
Dark Iron Insurgent|FBn/e(AV.$&A=.+%AH./$AL-v$
Dark Iron Lookout|F;H5;(;94((;C44&;'4a&;05'%;*51$<34l$
Dark Iron Rifleman|FGb1K%GT1N$
Dark Iron Saboteur|FG`1Y(Fo/v&GZ1e%H=17%GO1S%Fj/l$Fa/h$G$01$
Dark Iron Sapper|FAX.7%
Dark Iron Shadowcaster|FHa0t&
Dark Iron Slaver|F<E4W&;X4y%;W4E%;w3e%<,4w%;44z%<L4g$;P4^$;w5+$;m4;$<Z4I$;}4`$;S4m$<B4o$<b4^$<N4M$<<4b$
Dark Iron Spy|F><2V)>K2Z%>52Q$>>2N$>62a$>H2N$
Dark Iron Steamsmith|F;[4o%;U4}%;Q4`$
Dark Iron Supplier|FHb0t$
Dark Iron Taskmaster|F<<4Y(;J4R&<D4`%<24`%<&4;%<&4N%;e55%<#4_$;E4_$<&5$$;w3d$<d4i$<[4J$;k4x$;q4m$<P4^$;s5/$;S4m$<B4{$
Dark Iron Tunneler|FG[1l)GQ1a(G%00'Fr/y&Gf1W&Fu/q$GK1U$
Dark Iron Watchman|F;83F&;*3I%
Dark Ranger Anya|GSS9$$
Dark Ranger Clea|GSw9/$
Dark Ranger Cyndia|GSk8}$
Dark Summoner|FT^+O&Ti+@$
Darkeye Bonecaster|AW$:Z(Vn:T'WA:l'VL;.'W#;K&Vc;4&W0:u&V8:Z%Vu;/%V>:p%W1;F%WA:f$W7;#$WN;@$WH;#$W@;)$VD:e$VT:d$Ve:e$Ve:v$VK:o$WS:Y$V:;-$V_:n$W8:J$W%:i$VQ:v$W?;=$Vy:t$W%:D$Vx;<$W1;-$Vp:n$
David Langston|F6U9E$
Davitt Hickson|FSU8a$
Dead-Tooth Jack|F3<3p$
Deadwind Brute|F/G1m%/w1n$002/$031n$0?2)$/k1h$072<$0%2$$
Deadwind Mauler|F/S1N%/x23$/N1=$/D1J$/L1V$
Deadwind Ogre Mage|F0.26%/g1g$0B2-$011k$/S1o$0>26$/S1d$
Deadwind Warlock|F/F1M&/?18$0*1[$
Death Cultist|FWd/.$W?-i$
Death Singer|AWP*0'WW*H'V*)W&Wa*5%Uj-z%WW*+$U})a$Wj*A$W*(l$U&.Q$Vp(z$VU(k$U8.?$Uq)U$U{)N$U}-}$UJ.B$UP.-$U}-N$
Deatheye|,/j0K&/F0R&/s0G$/70M$/,0S$/c0#$/e02$/Y0>$/90[$
Deathguard Bartrand|FTC<l$
Deathguard Elite|FTv91+U1;{(
Deathguard Kel|FUy9@$
Deathguard Oliver|FT7<r$
Deathguard Phillip|FT<<i$
Deathguard Randolph|FTE<n$
Deathlash Scorpid|(7D3#%9U17$9V2j$7q2D$7a20$7{2A$9O3G$8T1^$7L1K$9J3S$9P1a$
Deathmaw|,981:$8:0<$7v0h$9D0`$
Deathspeaker Selendre|JVP(a$
Deathstrike Tarantula|(1#.>*1%.*(0n-w&/u,}&0d.&%07-8%0`-d%0m-o$0p.>$0o.,$0A-$$0;-X$0,-9$0d-A$0i-L$0,-,$/n,c$0(,h$07-H$0e-V$0r-d$
Decaying Horror|7U^1z$Uo1v$
Deckhand Moishe|FI42P$
Decrepit Darkhound|2VD;z'V-;y&Ue;X%U;8q%U?:[%U%8G%V19(%VP8r%VN;z$UB8[$Us;}$TC7q$UN;r$U^;J$UI89$U<8.$Uz8i$V4;k$U(;6$UD;7$Us:P$V98[$VM91$VG;f$V>;S$U2;_$V68g$V&8}$U+8b$TM7}$UA9_$U-;h$VM9$$U%;#$Ua:P$Ue8T$U298$U.;T$TO8=$Uv8v$U39*$V+;b$Vf8U$U78:$T^8X$U28I$U{;l$UZ8J$Tv:h$V;;c$UY:C$VO8_$U)9<$T}80$VD8g$Ts:[$VK;K$UC9n$Ul8_$V)<-$
Deeb|JWV8k$
Defias Bandit|F3:3o+4[9i'3E5w'3#7g'4W7P&3%8#%3/5w%3N8/%2p8*$4b9Y$3I5[$3-5b$3Z8/$3<5c$4R76$3X7}$317i$3T8=$3/7}$
Defias Cutpurse|F4}8R,5/8E'4,9,'4n8E&4v8n&4t8`%4m8b%4p8{%4f8:%4y8G$4^9,$4`8s$
Defias Dockmaster|F2f7w$
Defias Dockworker|F2f7q&
Defias Drone|A/X9f%
Defias Enchanter|F/c9&&/M6l$/g8q$/L6w$
Defias Footpad|F3(;9(
Defias Highwayman|F.z=0(/,;X'/I;a&.q=5%0L:o%.y<6$/5<+$/A;m$/6;f$/)=#$/'<U$//<:$.}<b$/9;z$/(<k$
Defias Knuckleduster|F/A=4'/.;l&/,;z%0H:p%/U=D$/$=;$/L=%$.w<8$
Defias Looter|F/n<O+0d=:*0P=))/b<c'/`<?'1:=u&1$=x&/f<R$1-=m$1D=i$/{<K$1M=e$
Defias Messenger|F/d<K$
Defias Night Blade|F/f8w(/N6o'/f9+&/R7#%/f8n$/_8u$
Defias Night Runner|F/Z6o&0*9'%/f6v$0/8o$/y9/$/w8v$/d6B$/Y6X$/m8}$/o6y$/O6a$/s8i$/j6j$
Defias Pathstalker|F/@=2&/d=$%/A;j$/5;z$/.;q$/7==$/*<<$/K;[$
Defias Pillager|F/f<V.0j=?(/l<K'0T=X'1H=f'1$=z&/d<c%0R=%%/w<Q$/`<C$/X<g$/q<;$/d=%$0Z=3$0J=U$14=w$1<=p$
Defias Rogue Wizard|F5)5C)4J9j&4p5O&4C9l$555I$4w5?$4T9r$3#7`$555X$5E5@$5*5($5<5+$5I5P$4z5-$5C52$5(5W$585@$4W7L$4m5D$
Defias Smuggler|F2Y<J+2z<@)1h<;(1Y<i'3(;{&1:<)&2X<?%3,<@%1_;l%2t<K$2}<)$3'<I$14;p$0k<8$2j<N$19;y$1S;w$18;g$
Defias Thug|F587D3537S,5?77+5_78*5F7I)5*7=(5m75'5V7,'5N7;&5570%5f7'%5)7M$5B7T$587[$5U7B$5?7#$
Defias Tower Patroller|F/B9r%
Defias Tower Sentry|F/C9m%
Defias Trapper|F2+=f,2{;}(1:<,(1m<;'2f<K'16;l%1d;m%2-=[$2q<H$1v<2$1c<m$1Y<g$0p<8$2Q<8$1K</$
Defiler Elite|GL`.>'
Delia Verana|FN}5^$
Demnul Farmountain|F@j4`$
Derina Rumdnul|FDF5j$
Dermot|FNf8x$
Devlin Agamand|AVJ:p$
Devouring Ooze|UUe1w&U`1c&UV1z%Up1X%
Dewin Shimmerdawn|FDQ6:$
Digmaster Shovelphlange|H=6/y$
Dire Condor|(3P0,&5:0k%5$0N$3R0@$3j1_$4i0J$3P0I$3N1$$3_0I$5A19$551%$5A0w$3R/s$5*0Y$4n0>$3X0d$4z0?$
Disassembled Mechano-Tank|P?P6E&
Disciple of Blood|FV4(Q+
Disciple of Frost|FUv(V,
Disciple of the Unholy|FV0(8,
Disciple's Training Dummy|PV+(G&
Diseased Black Bear|(SP4c%Sc5`$SH5&$S}5X$Sk5}$T>5B$Sl58$S04z$T,5b$S:4p$SH5G$T45Z$T358$T15l$SV5u$S95'$Su5O$SQ4x$SV5X$SK4q$S(5($S85G$SH57$SS5>$T%5G$T,5O$
Diseased Flayer|AW#*z&Vr*t%Vr*d%U^.#%V3-d$W4*o$VX)+$V,)j$VB)V$Vh(e$Uc-t$Ud)E$Ut.#$U1.C$U0.X$V%-g$Vg),$
Diseased Grizzly|(Tf1Z%T:2L%TR2-%TS1h%T:1O%Tc1D%TK2S%Sn2`$T+19$TC2,$Ti1w$TU3&$TD2o$Tq2i$SA2g$SR2E$Sc2z$Sc2F$T^12$T42,$So3)$So2J$T91A$T-1N$To18$T#1C$SH2`$TD1w$T<2e$T`2z$TO1P$T23-$SZ2<$SS2T$TF2<$U$1J$
Diseased Timber Wolf|(618-+5_7U)5t7L'5Q7^&5E7k&6$7h%677t%5p8,%5m7Y$627L$6.7^$587j$5O7m$6%7v$
Diseased Wolf|(Tm4'%Tg3Z$SZ30$UH3c$U{4#$U?4#$U@43$UY3s$V33k$Sg3K$VM3R$T;38$T`3u$U%3u$VD3Y$T,43$Rq3)$Ti31$U&3b$UQ3H$V=3d$Uj3A$T44=$T_3d$TU4$$Tp3t$Ti3A$T^4^$T$4<$VD3I$U?3k$
Diseased Young Wolf|(5z8(,5[80*5m8)(5x7u'5I7v'4F8K&5q82%5R8+%4`8:%6#7k$5O7k$5T7_$4^8U$4o8J$4n84$5f7R$
Dockhand|F7N;[%7Y;k$7;;U$7.;Q$7;;k$
Donna|F649s$
Donni Anthania|F4z8>$
Doomguard Commander|3,D0P&,{1M%,Z12$,&0l$,80U$,?0c$,k0y$,%0{$-#0z$,-0`$
Doreen Beltis|AUJ93$
Drac Roughcut|F?d/p$
Draenei Protector|F2@0?%
Dragonmaw Battlemaster|JEK1r$
Dragonmaw Bonewarder|FE:1E(E;1i&Dx1:&EC1K%EU1o%E,1.%E81X%ED1p$
Dragonmaw Centurion|FDb0x'E?1E%
Dragonmaw Grunt|FC&1W+Bt1_$Bs1M$BL1G$Bj10$Ch1O$Ce1X$Bt1@$CN1A$B_1I$
Dragonmaw Raider|FE=1`,EU1w,ED1k(E@2E'E21W&EH1y&E;1t&EQ27&E21;&EP1i%ET2)%ED1)%Ei28%EG1X$E^1j$E92T$E>14$E.1K$El2E$Ee2.$
Dragonmaw Scout|FBv1V)Bd1E'C-1T&Bx1D%Bc13$Bu18$
Dragonmaw Shadowwarder|FDf1#%D`0r%DX0{$E=1C$
Dragonmaw Swamprunner|FE@2b%EJ1?%E>1m%E;1?$EV1q$E.1U$E(18$Db0u$
Dread Commander Thalanor|BUg(2$
Dread Weaver|AVP)I%V.)j$VZ(W$Uk)N$V^(i$VN(m$
Dreadlord|3,I11$,.1'$,Q1K$,x1N$,O18$,A1'$
Dreadmaul Brute|F090W%010p$070f$0;0p$
Dreadmaul Mauler|F.A09(.=0+%.H0,$.005$
Dreadmaul Ogre|F0(0g&020b%0*0X$070q$
Dreadmaul Ogre Mage|F040f&0@0a$090V$
Dreadmaul Warlock|F.30:'.<03$.,00$.G0$$
Dreadscorn|J.T0o$
Dreaming Whelp|-1114&1:0t$0u1'$0s11$
Dreamtracker|.Q?,y$
Drill Sergeant Steamcrank|F?Z6N$
Drunken Footpad|FOe5q$OW5m$
Drywhisker Digger|FLU-+'L:-?&LB--%L4-J$LP-4$La-7$LO,x$LL-?$
Drywhisker Kobold|FL=-m'Kr-m&L/-J&K^.#&L--n%L7-f$L$-G$L7-v$LF-d$Kw-_$Kh.'$
Drywhisker Surveyor|FLV-6&LE-?%LS-#%LI-+$
Duggan Wildhammer|JS{0C$T_-i$U)/x$So.2$
Dun Garok Mountaineer|FK=4j2KH4u(KJ5&%KB5*$KZ4{$Ki4z$
Dun Garok Priest|FK=4i'KV4u$KE4r$
Dun Garok Rifleman|FK?4l(KF4x&K^4o%KR5#%
Dun Morogh Mountaineer|F?h92(@h1g'>t3p&>i3t%@@1b$?71X$@<1m$@S1o$?>1D$?>1P$@z1Z$>w4^$?$3y$
Durtham Greldon|FAn5.$
Duskbat|(TP=>'St<F'S}<Q&T`=-&T==)%TM=,%T%=5%Si<p%T}<U%T3=4%Sm<A$TE=A$T$<A$T2=B$S}<h$T{<w$Tz<d$T$<}$Tn<y$U.<r$U.<g$T7<[$Sv=*$Se=1$
Duskwing|(Td.c$
Dust Devil|70E<b$-O3l$2v<u$05=*$1U<Z$1X;J$/n=L$/L:($
Dustbelcher Brute|F;%-y$;X0>$
Dustbelcher Lord|F9o1r&9w1c%:&1t%
Dustbelcher Mauler|F:i1J':I1d&:f1a%:m1o$:I1n$
Dustbelcher Mystic|F=8-c%=,-n$:p1N$
Dustbelcher Ogre|F;[0>%;&.#%
Dustbelcher Ogre Mage|F:)1o):.1d%9y1n$::1q$
Dustbelcher Shaman|F:i1N%:81f$:d1l$:B1n$:Q1Z$:[1e$
Dustbelcher Warrior|F=6-k&=:-_$=.-W$
Dustbelcher Wyrmhunter|F:j1P&:Y1n$:t1n$:^1^$:m1^$
Dwarven Farmer|FIi,[%CH4e%C951$CW43$CB5;$
Eastvale Lumberjack|F4?4O&
Eastvale Peasant|F3y4X(
Ebon Knight's Training Dummy|PUy(H&
Edan the Howler|J?W7{$?G7Q$
Edrick Killian|FSU9;$
Edward|FSz9D$
Ejector Mechano-Tank|P?M6F$
Elder Black Bear|(@e0&&@W/i%>81%$AS0N$Af09$@y0j$@S/R$?C/_$Af0P$?S/J$A#0<$>F/T$?L09$AW0C$@30A$@30V$@D0c$@j0N$?Q/e$>A11$>R/M$
Elder Crag Boar|(@(7+&>R55&?;5=%?H8x%>`5_%?43R%?*42%@E7O$>H5P$>T5&$?Q2n$>@3=$?380$@R83$?H4*$A:7@$?E9<$?A3`$>e4p$@f8_$?Z8v$>}4v$@m89$?Y7h$?43m$>m5[$?X9S$@J96$@W8K$A.8b$>H5+$@G8}$>Q5Z$?B50$@b84$?s9K$>y5O$>}9V$>a2A$@b9+$?53}$>n3H$>;3R$A*8V$?c25$>O4X$?S8f$@&9O$@(9<$>=2{$@b2%$@h8L$A-8<$@$9b$A27m$?}2:$A67S$>V4n$@=9A$A&79$
Elder Crag Coyote|(;D08&;-/[&;/1K&;[0u%;R0,%:{0#%;?1[%;&/b%;G/u%;G0L%:m04%;<0=$;=1J$;V/h$;h1)$:u0F$;515$;_0X$;S0a$;,0?$;r0g$;@/g$;01`$:o/r$;;/w$<(0G$;l0R$;30-$:z06$;T0k$;f0&$:x/L$
Elder Dragonkin|-1c,A&1R,I$1?,r$1e,i$
Elder Gray Bear|(L48[&M45Y&Mc3A&Nn4w%N#4+%L14j%M&9*%M<7R%NA8g%LM80%M/7n%MU32%M$3r%N;4A%Le7c%Oq8S$NY4w$LB8_$Lm8`$Lg7+$LH4c$L47u$L:8@$Lt3g$L;80$ND4Z$La79$LC7q$O18I$N$3w$LM7b$O<8o$M#8d$N/8)$M,4y$LJ50$M#44$La4P$Lr82$Lm8E$M#4S$O:8a$Mz8u$Lf85$N#3H$L{8T$Ln4:$M#8v$OZ8o$On/c$LR77$N03[$L.4R$L/4@$L[7T$N>7y$Ny8E$O58T$LX4/$MD5X$
Elder Lake Creeper|7Qx8y&Qy8i%R19-%R.9<%Qw9-$R&95$R78}$Ql8v$R-8v$Qq8a$
Elder Lake Skulker|7P}99'Q190$Po9Q$
Elder Mesa Buzzard|(J,42$Il3G$I+1'$J%3'$Iy3B$J:45$It4<$Ic3[$
Elder Mistvale Gorilla|('=8d&':8F%'Z8U%'28P%'I8W%'O8K$'&8g$'z8w$'+8z$'G8v$'j8Q$'/8n$'F8A$'89%$(18f$(*8m$'F8c$'g8D$'/8Z$(=8f$'P8;$('9%$
Elder Moss Creeper|(Kk5@&Kn5X%KL5>$L(5=$Ku4W$Kd5Q$LA5j$Ky4f$L{5q$L_5o$Ll5x$L(4Q$M#63$Lm5i$Lt5c$L356$LO5'$L(4a$L(5/$Kw5)$L05R$L$5m$LH6$$
Elder Mountain Boar|(@8-L'@B-w%@2-o%@8-e%@.-C$@>-0$@P-v$?n,W$@*,j$@K-b$?[,j$?p,c$@+-Q$
Elder Razormaw|(FG/$(F`/%'G`2c&FI/8%FM//$FQ.t$Gy36$GN2N$Gu3?$GW2R$Fi/6$Gh38$
Elder Saltwater Crocolisk|(,Y9=$+D8T$,795$,{:%$
Elder Shadowmaw Panther|((X7}&(<8-%(78z$(J8'$(V84$(=96$
Elder Stranglethorn Tiger|(-'8.%-'8i%,y87%-C8n$-+8R$-#8^$-=8x$,r8t$-,8x$-38J$,y8K$
Eldin Partridge|FSo9P$
Elemental Slave|7P+8i'Oz8o%P88t%O29)%PJ8m%O=9T%P@8v$O29Q$OO8w$O:94$P*8v$OA8y$P>9'$O19b$
Ember Worg|(860+%8o0$$9C0y$7i/u$7b0T$7{0A$
Emerald Ooze|UNF,c(
Emogg the Crusher|H@w-3$
Emrul Riknussun|FAN4w$
Enraged Rock Elemental|7:E.V):A.J':4.M$:;.a$
Enslaved Archaeologist|F<a4g&<e4r%<U4q$
Enthralled Atal'ai|F1W,}&1Z-1&1[,f%1g,r$
Eric|F4$4b$
Erich Lohan|F5E:n$
Erin|F4z2?$
Erlan Drudgemoor|F335`$
Expeditionary Mountaineer|G7d6w$7p6Y$
Expeditionary Priest|G7l6Z$
Expert's Training Dummy|PA$5(%6*9B%T,9<$
Eyeless Watcher|AWZ*='VT(y$UH.=$V8-X$
Fardel Dabyrie|FL$0($
Farmer Getz|FMj8#$
Farmer Kalaba|FMB8*$
Farmer Kent|FLr6h$
Farmer Ray|FN)8?$
Farmer Solliden|JUL<'$
Farrin Daris|F155%$
Faulty War Golem|;;-5B$;f5<$:o4M$;93U$;w4[$
Fedfennel|J5j6-$5Q5y$5r5z$5v5p$
Feeboz|FLh/9$
Felbeast|2.U/h%.H0@$.5/s$.>/i$.E/^$.s/n$.D/s$.X0>$.X0%$.e0Q$
Felguard Elite|3-/0e&->0^&->1-%--1O%,70}%,q1,%-70W$-^1I$-M0p$,c1($-A0k$-g1C$,l0h$-V10$-[1'$-;1K$-B0z$-U1Q$-U1B$,d0q$-L1*$-T0z$-^18$,t0r$,}0j$-+1)$,X0{$-31/$,G0y$-:1:$-*0q$-10y$-M1:$-:0r$
Felguard Sentry|2-o/;%-V/V$-P.r$-b/'$-g/T$
Felhound|2-l/J$-i/+$-?.n$-j/8$-^/S$-O.q$
Fellicent's Shade|ETg7>$
Fen Creeper|7FI41$F*0y$F%0f$G@3l$FC1Y$FB2H$Eq4$$F%3{$F?2l$Fv3?$F^1g$F047$Fh5%$Fd4h$Eb0p$FI4I$F?3%$E=0f$FV4T$
Fen Dweller|7E`56%E;5+$D+0/$Cl/c$Dy0/$E04s$Fe3f$EF4Q$E[4k$DN00$G43Q$EE4e$CK0'$Fk3J$E45>$D;/r$
Fen Lord|7Fo3G$Fe3d$G43R$
Fenros|J146$$0r5{$1%5j$1*5u$0j5i$1S5x$1B6%$1I5y$
Fenwick Thatros|FQ);#$
Feral Crag Coyote|(;,.H';{.*&;U.L&;b.:&;K.B%;I._%;t.8%;l.N%;X.[%:x.2%;K.3%;=.P$;5.'$:u/:$:o/1$:c.z$;,.4$;a.-$;?.-$;=.>$;s-x$;p.Z$:j.U$
Feral Mountain Lion|(K^5>%LT6/%Li6#%Kg5H$LZ5q$K}5d$M/6,$K;51$Ko5^$K{5J$L'4x$M*5k$L-5j$L05I$L(5T$
Ferocious Grizzled Bear|(R4<E&O{<k%R=<'%P3<%%P;;U%Q.<N%Pc<#%P)<O$Ql<k$R6;s$Qa<<$Om<V$RV<%$R[<9$Qb<Y$Qz<3$RE<6$Oh<j$O^<f$PQ<)$R(;u$Ps<.$O[<p$Q0<=$PE<$$Pe;[$RJ;{$Qv<E$P?<-$PZ;e$R3<0$
Ferocious Yeti|FNB7>)NR7@(N?7N&N_7>$N07J$
Fester|AUq(O$
Fetid Corpse|A1_4`(1W4q'1j4V%1h4i$1i4I$1r4k$
Fetid Zombie|AS<3'$S'2x$S+3*$
Fillius Fizzlespinner|F@x5H$
Fingat|J01-d$02-{$/v-{$0'.#$08-m$/x-d$0&-p$
Firegut Brute|F8X0u'8d0p&8F0_%8O0N%8e0f$8M0l$8S0W$8E0q$8m1'$9$0Q$9'0G$8^0^$9,0z$8r0i$
Firegut Ogre|F8S0v&8Y1+&7x15%8s1B%8G0?%8H1/%8C1>%8#1'%8S1=$8:16$8e0r$8S0=$8i1'$951)$8`0h$8+0b$8+0U$
Firegut Ogre Mage|F8O0b'8g0n'8[0z%8E0h$8q0d$8S1&$8Y0i$9&0b$861/$8_1A$9,0y$810X$8u0W$9#1@$8J1A$9.11$8w1($940`$
Firetail Scorpid|(7b5D%7}4o%7}5;$7{5-$7p58$
First Mate Edgar Flores|F7-;}$
First Mate Snellig|AFU5V$
Fizzles|(5M;#$
Flamekin Rager|27c4M&7P4U&7o4^&9-3=%9I2+%9=1_%
Flamekin Spitter|2871(&8O0{&6t1+%
Flamekin Sprite|26v1&&891(%8J0v%
Flamekin Torcher|29J2-&9?1`&9-3=&7n4Y%7S4T%7a4M%
Flamescale Broodling|-8M5L%7k5b$7?5Q$785a$7}6/$7p51$705X$
Flamescale Dragonspawn|-7-4j%7D4q%8B5r$8C4_$8T5b$784a$7^5#$8H5X$8T5m$7j4y$
Flamescale Wyrmkin|-8D4P'7^4v&8K5h%7V5'$7X4o$754q$734g$8S5t$7c5($
Flamesnorting Whelp|-EZ/D%En/^$EG.w$E6.j$FJ/_$E/.s$Ez/_$F)/g$ET/:$
Flesh Eater|A1M8z&1K8f%1Z8d%1H8p$1h8}$
Flesh Golem|BS%4E$Ry3a$
Fleshripper|(/p<s(0E<p%06;q%2c<y%1P<x%05<z%0-<@%1f<x%0G;`$1I<S$1?<?$2E<{$1k=t$/g=5$1;:k$0z<&$0%=D$1e=U$1*<V$0w<6$0z<Z$0W;z$1X=B$1I:o$2a;k$1l=<$2'=*$0i<I$0G;q$0b<($1s=W$1S<P$/y=0$1:<S$1e<d$18:w$0=;A$
Foe Reaper 4000|T/i;l%2^;i$0/<<$2r;z$1'<o$0n=U$/y<:$04:c$1{<^$0#;n$1t<P$1{<5$1}<H$06:V$2O;T$2Z;M$1(=+$0w=L$/h</$0::H$0e=($0M:`$2U;q$2-<;$0s<s$/s<2$0s=-$2p;k$/s;t$3';o$1><K$2m;_$0E:R$1g<I$2@<'$00;P$21<I$0A:j$2P;{$0w==$
Foreman Bonds|FLi8O$
Foreman Cozzle|F-+6s$
Foreman Jerris|HWp3v$
Foreman Marcrid|JUw3O$
Forest Lurker|(@10#%>I/S%A<0>%?x0;%?X0A%@`/i%AF0.$@a0)$?Q/p$=v1/$@a05$@a0F$A,0=$?d0F$@N/n$@[/Z$A@0O$A20L$>H/g$@-05$@+0L$AG0F$?K/y$@>0_$?T05$@V0,$>S0}$?o0@$?>0G$
Forest Moss Creeper|(O?6J%OU56%Ml8z%N&5x%Mi5[%O?5W%M;9X$MT94$Nr5@$M`4m$NZ5G$Mp5j$N,4l$OC5.$OU65$OZ4z$My4o$O063$OA5x$OQ5R$Lv99$NB64$Nc6*$N:5d$Mm8l$ML4w$MR9M$NH6($M,44$Mq4t$NQ5C$OB60$O;5l$Lz9b$N75M$Lw9S$Mz5V$M&9G$
Forest Spider|(3`8r%4B9.$4D8r$4l9*$3f8S$3I8A$3{9Q$3r8v$3k8;$3w90$4+9q$3R8^$4e9U$3>8i$3Z9C$
Forsaken Bodyguard|FJZ/c'
Forsaken Courier|FJZ/c$
Forsaken Raider|FN*6=(
Foulmane|ET@3o$
Fozruk|<Lh/9$
Fradd Swiftgear|FFv4,$
Franklin Hamar|F4k22$
Freezing Ghoul|AS-3#'S:3%%SF3)%SL2t$S:2m$S32f$
Frenzied Plaguehound|2Ww/r'V{,@&Vm,T%Wd+r%Vp.8%V?+4%W&-$%VX*A%Vn*-%X>+e%W..a$W8/W$Vv,3$VK*J$WV,[$W5+,$WI+E$WQ,H$W.,i$X1/t$W1-6$W'*/$WW*m$V{,r$V4*H$W(+)$WG*v$W//N$WQ,$$W6,L$WH,8$WY+8$VT*t$Wg+T$Vf*K$VK+t$W@*n$Vh.`$W%,O$V_.;$Vi+6$Vv,`$Vo.S$W%*N$VX+$$W<+c$W[,l$WA*e$W^,C$W_+M$X&+7$Vw-1$V`,B$W2*R$W/+>$WG+6$Wj+/$W?/L$W^,&$
Frostmane Headhunter|F?69k'?::.'?8:L%?;9}$?(:*$@`7v$At6($?A:A$?w7b$>v::$?4:=$>x:K$
Frostmane Hideskinner|F>{:/&>t:D%?*:G%?::D%?0:*$?2:8$
Frostmane Novice|F<R93&<K9A%<=9E%<A96$
Frostmane Seer|F@`7O*?n7Z*@i7X'@h7e%?w7X$@r7M$@%7j$
Frostmane Shadowcaster|F?0:C%?-:2$?#:7$As6($?99j$?@:=$?%:M$
Frostmane Snowstrider|F?4:0%?:9i%@[7W%Ar5t$?29r$?B9r$?;:G$?t7^$??::$@f7z$>w:7$@f7e$
Frostmane Troll|F?59f'?99r$?+9l$?C9h$
Frostmane Troll Whelp|F<Q9G.<U:8,<t:P,<T97+<Z9f)<M9Q&<>9I&<N9[%<c:?%<a9W%<G90%<^9@$<d9l$<Q:,$<g:I$<D9A$
Frostwolf Battleguard|GPD5@)PT57'
Fungal Ooze|U1o-,$1`,s$
Galley Chief Paul Kubit|F7-<($
Gammerita|(Ny+&$
Gan'zulah|F.@:C$
Gangled Golem|AVs(R$
Garneg Charskull|JE@2a$
Garr Salthoof|F$V9?$
Garrick Padfoot|F5>7#$
Gath'Ilzogg|G4D/S$
Gearcutter Cogspinner|FAH4h$
Geoff|F5v:6$
Geomancer Flintdagger|JLK-D$
George Candarte|FMp2{$
Gerard Abernathy|FSe9B$
Ghost of the Past|AS'-p$
Giant Buzzard|(;M16(;L1@&;}11$:m0Y$:^1)$;,1R$;E0V$:y1R$:d0a$:u0C$;N0&$
Giant Ember Worg|(7V5A$7h5V$765P$7p5A$
Giant Grizzled Bear|(RK=Y&R@=.&NF<(%OQ;z%Nv;l%RM=F%O-;x%R6=&$RC=a$RT>#$N2<6$NW;O$R@<O$OM;h$R'=+$NL;x$O^;k$R(=e$N.;M$NI;k$N8;V$O=;[$R6=u$N9<.$RG<l$Nk;y$OD;{$NI;G$RF=r$NX;e$O_;M$Rb=K$RV=D$R?<Z$RN<c$R;<u$
Giant Moss Creeper|(L?8I&Ls8e&O-8Y&La9.&L87X%NI8g%Ln7}%O>8K%M}8z%L58?%M%7Z%Nu4m%Mb31%M13^%MB5d$N75%$N68b$ND4Q$LO45$M;5l$OF8;$LD48$Lk57$OW8@$M'7r$LW8($Lt95$OF8g$LP4x$Lg8a$NI9)$N73w$Ly3o$P=8^$Lk5Y$L}5)$LK8Q$M+8m$L:4>$MG3J$Na4S$L08^$Lj4`$M$4$$Lf8+$NZ8Y$MK5S$L57n$Lt4K$L{8A$LA8c$My5.$L@8&$N-4N$M.4p$Ok8O$L`5I$O08/$M`3@$N<8o$
Giant Plains Creeper|(J4/z%LJ1M%LQ1>%J:/_%JM0&%Jq0;%LN1a%J#0%%J`0+%I}/d$J*/[$Lh1n$J[0G$J10D$Lv1v$Lm1z$L_1u$L`1e$IE0y$J9/n$J1/T$J2/e$Iy/R$L019$IV1/$L@1T$Jl0E$L^1M$J-0Y$Jw0/$L<12$JO0L$L{2&$L01*$
Giant Wetlands Crocolisk|(Fp59%G@4X%F}4z$Fm5'$G/4x$G24/$G&4j$GH4%$F^5/$F^5G$G+50$
Giant Yeti|FOx76(PG8/'Of7T'QB7_&Oo7G%OZ78$Pa82$Pi8)$Of7?$Op7&$Of7d$Q47o$OE7c$OT7a$Oh7-$Pb7z$P-82$Ps7{$PW8*$Q$7v$PN7}$
Gibbering Ghoul|ATK+J%TM+`$Tp+:$Tv+C$Ti+V$U(+K$U&+<$
Gibblewilt|J@^9W$?}9y$
Gil|F5r:G$
Gilmorian|J0z+r$
Gimlok Rumdnul|FDG5j$
Gina MacGregor|F0g;0$
Gish the Unmoving|EUx)v$
Glassweb Spider|(<}2m&:i3U%:n3@$:l3+$;T3C$;L32$;S3M$;M3_$<935$;G3G$:c3I$:Q3=$;[38$<)3*$;i3($<+3;$;U2}$
Glommus|FQ*7F$
Gloria Femmel|F4s25$
Gluggle|J,Y8>%,I83$,U8L$
Glyx Brewright|F%q9P$
Gnasher|F=R/v$
Gnawbone|JFQ3`$FB3P$FX2g$Fj3)$F:2Z$FY3O$
Gnaz Blunderflame|F+'5D$
Gnome Citizen|FA<4h&@t4d&AB4Z&A)4p$
Gnomeregan Evacuee|F@.3}'@C:-%
Gnomeregan Trainee|F?Z6P/
Gobbler|FEm5*$
Goldtooth|F3B8T$
Golorn Frostbeard|F?&6t$
Gor'tesh|F7}4;$
Gorefang|,S1;#$
Goretusk|(1D:x&0R<E%1T=,%1%<G%0C;i%0[<>%1P:w$.{=@$1b<m$1C<l$/w=+$0P<i$1c<O$1B:j$1J<Y$1*<X$0G;4$0,;=$0%;Q$0G<J$05<3$0-=3$0H;O$0*<`$2M<}$0N=C$/T=2$1h<c$2.<j$06<C$0o<*$/0=e$/>=e$0A=3$0t<;$/e=D$0Q;y$/)=H$1t=C$05<R$1A<L$1m=R$/2=L$2;=Q$0r<P$12:m$0=<y$
Gorgon'och|J8f0r%8`1.$8h1)$8S0x$
Gorlash|=&r7v$
Gothard Winslow|FS28O$
Gradok|G>k.=$
Grand Admiral Jes-Tereth|F749,$
Grandmaster's Training Dummy|P6(9@&@{4}%6;9;%T)9=$
Grandpa Vishas|GQS7z$
Granistad|(N33a$
Grave Robber|F119T&
Gravis Slipknot|JQ)5t$
Grawmug|F=T/v$
Gray Bear|(NJ6/&Ni5<%M{5d%Lz9P%M[8v%Nf6,$NW57$NI5N$Mf9-$MV9D$Mp8x$M996$N-5N$NA5X$NH59$MK9h$Mr5M$N35z$My5w$OJ5/$O:6,$OC6B$N=5t$Lg9A$OZ6G$O65:$OW5+$OM5W$M:8S$N,6($Oj5W$M09Y$O^67$O^5N$N}58$O56=$M}5F$MR9Z$N+5=$MP96$
Gray Forest Wolf|(476f,4G5j'465D&4+6i%475q%4?5R%4,6Z%3x6k%4C6&%4b5u%4J6Y%4;67%4>6^$405x$4L5Z$4;6s$3x5D$3x6J$4%6/$3j6c$4T6d$4=5e$4160$4F6u$4=6J$4&5N$4:6$$4P6=$3u5j$4U5v$4-5Y$3m6R$4^6.$
Gray Ram|(?>4M$
Great Father Arctikus|J?-:'$?1:8$>z:<$?::+$>v:0$?4:G$
Great Goretusk|(/l;K%4I2f%3e1s%4N2o%3G20%4Z2x$04;,$0H;&$3a2^$5[0p$3_2($3s1v$6+0y$3K1{$0T;$$411g$/p:n$4f2j$/m:9$/m;'$6#18$1*;$$5&2Z$5z0}$432;$0v:`$3J2?$/i;x$/p;f$3_1M$/u:N$/o;5$3z1j$0a:Q$4r2c$/Z:1$3g2f$3f1g$3U2/$5n1($690}$0{:s$
Greater Duskbat|(U+9G'U:;)&V38t&Uv8m&U,;C&U@8H&TP9o&TD:%&VD8t&U1:o%U);)%V^8T%UY:v%VZ9(%V4<+%U.8@%T{8[%Ua;5%Uc8j%Vg8a%U';W%Ua:U$U#:_$Uj:P$Td9i$UI;j$Tn9T$Tj:w$V[;}$Tt;*$Tq:E$Uo;t$Uz<-$U+8w$U-9*$U=9W$U+8Q$TO:3$V>;M$V891$Ub:@$U%9b$U@8($VZ<-$U59M$UO8?$Vj8x$Vr8p$TY8C$U:8U$Uz:q$VC8T$V*:i$TM7l$Ur;^$Ta8f$T_9{$Up;I$U>84$Uk::$
Greater Fleshripper|(1M>7&0C;%%1):d$0b:k$0*;%$0q:z$0a:Q$0{:^$0>:_$02:z$
Greater Lava Spider|(;o5W&;Y5[%;A5T%<#5E%:K5S%;)5R$<=4{$:L5m$:Q5d$:n4Y$:d5L$:j4n$;S5e$;-5H$:S5x$:r5Z$:n5F$<.5`$:J5}$:j5f$
Greater Obsidian Elemental|78^4.$7X5/$8A2w$7`4V$8[3r$9>2%$7W2}$9=2F$
Greater Rock Elemental|7:91I':I26&:a2%&:.1<&:V24%:T2?%:'1F%:F2&%:R1y%:>17%:R2-$:m1w$:?2<$
Greater Tarantula|(5-0T'4s0M'4y0Z%5#0e$3Q/c$4g0?$5+0t$
Green Mechanostrider|P?Q6T$
Green Recluse|(2<5J'2?69%1=9p%2H6h%2A6N%2655$2E6D$2>6*$0-9Y$2E5r$0J9_$0Y9e$2;4s$285w$0m9`$2<5c$/s9^$2@5+$
Green Scalebane|-0`,z%10,k$2#-o$1m.&$1r-j$1s-x$1}.'$2*-z$
Green Skeletal Warhorse|AUI99$
Green Sludge|UP&-V)P.->(P,.a(Oh.G'P4-Q&P'.p&Oz-f&OF.N&P9.i%P2.v%P7.U%P7-[$OT.T$O5.@$O^.L$P$/'$O1.N$O;.Y$PD-S$
Green Wyrmkin|-0o,3$1I.*$0a-;$0u-`$
Gregor Agamand|AWI:v$
Grel'borg the Miser|GPG7c$
Grik'nir the Cold|F<S91$
Grimson the Pale|FP5;-$
Grimungous|>O1,1$
Grizlak|J@r/w$
Grizzled Black Bear|(?q-L%>C-L%>M->%@%-f$>a.)$>b,Q$>J-X$>y/:$?c-?$>C.'$?&/J$?F,p$?V,a$@(-K$?[,k$>[-P$?H,c$?*/5$>+-b$>k/J$
Grol the Destroyer|3040e$
Grom'gol Grunt|F+s8x(+p8b',#8m&
Gruff Swiftbite|J2V:2$2m9w$2I:+$2a9v$2j:)$
Gruklash|J8'4)%9,46%9D6<$7w3r$9941$
Grunt Gargal|F<%22$
Grunt Tharlak|F1I/+$
Grunt Zuul|F1H/+$
Grunter|,/7/@%/7/k%/C/%$.o/J$/B/0$/7.x$/,/=$/5/Z$/'/J$/6/N$/*/T$.u/B$/5//$/..n$/?.p$/7.h$
Guard Adams|F4i20$
Guard Ashlock|F4=1r$
Guard Clarke|F4a1p$
Guard Hammon|F6.9M$
Guard Hiett|F4;1j$
Guard Pearce|F4<1l$
Guard Quine|F6-9L$
Guard Roberts|F4#7v$
Gunder Thornbush|F1.5$$
Gurubashi Warrior|G-15;(-15$(-<5C%-+5I%-@5M%-35f%-<5%$
Gutspill|F/N5$$
Gwina Stonebranch|FA15'$
Haggard Refugee|FLw<V,M(<_%M(<m%Lv<H$
Hahk'Zor|J8a0g%8E0e$8F0p$
Hakkari Oracle|G-75/%-,5E$-<5;$-<5F$-35Z$-;5&$-,5%$-*5:$
Hammerfall Grunt|FJy/J&Jm/j&Jn/Y%JT/V%Jz/p$Ja/=$JP/:$Jm/8$JR/H$Ja/M$
Hammerfall Guardian|FLZ.;+L+.5(LM.>%L;.5%L[.C$L9.I$LD.E$L2.B$
Hammerfall Peon|FJa/G-Jh/V+Ji/e(Jo/K&JZ/[$
Hammerspine|J?83I$
Hand of Ravenclaw|AQ%;B&Pq;.$P};6$
Hannah|F4j2Q$
Hans Zandin|FNb5h$
Harbinger Ennarth|U6*9Q$
Haren Swifthoof|G>j.=$
Hargin Mundar|FD45x$
Harvest Golem|P1};7*/t<5'20<#'1v=X'17=N&18=?&2*;r$/g<9$2-<-$
Harvest Reaper|P08:D'0::j%0@:G$0::S$0P:Y$0G:a$
Harvest Watcher|P2p;r&2:;Q&1y<T&2j;_%2.<D%0r<n$2#;Q$2,;V$1(=#$23;a$0j<u$0q=3$0b=#$2#<6$11=,$2+;D$0r<}$1(=1$0y=<$0j=+$0z=*$1l<I$1w<?$2a;h$2s;f$0y<t$3#;k$
Hate Shrieker|AT_+J)Tn+O&TO+R%Td+@%Te+_%X5-r%U%+Q%TT+;$Tw+6$Wt-m$Tr+C$U)+E$Wt.u$T{+_$X*.5$TU+`$Wl/;$W}/)$
Haunting Vision|AT#1c)Sk1V(Sn1l(S^1n'
Heavy War Golem|P;.5*&<'4H%;B4M$;k51$;N5@$;o4q$<,4U$<)41$;%4g$;F4m$;o4^$;k5&$;a58$;{51$;a4z$;y4g$;h5@$;x4N$;54-$;$4S$
Hed'mush the Rotting|EV+*Z$
Helboar|2-O/{%-[/p%-A/k$...{$-m/a$.//2$
Helena Atwood|FSu9/$
Hematos|/7e5a$
Hemmit Armstrong|FLZ6d$
Hepzibah Sedgewick|FSA8}$
Herble Baubbletump|F0y4b$
Heroic Training Dummy|SA&4w$6(9;$T'9>$
High General Abbendis|HSN(C$
High Priestess Hai'watna|H-35E$-?5I$-<5=$-*5=$
High Protector Lorik|GW04#$
High Protector Tarsen|FUq3R$
Highland Fleshstalker|(J#0H&It0g%IK1/%J;0b%J(0b$I&0w$IQ0{$Iz0Z$J90?$I813$J90O$I<1($J(05$I10}$
Highland Lashtail|(G=3[(G,2^%G1/z%Fx0L$GF3H$G20W$Fk0V$F10G$FT05$G+0K$G<2S$F{3%$
Highland Raptor|(F$0K%Fa0U%G,1&$FV0_$Fi1@$G72>$F>0J$FT0y$G-0l$Fs0`$Fh0h$F`11$G62N$Fv0i$G'2>$G-2E$G$2O$Fx1'$G#0a$G'2`$
Highland Razormaw|(FI/E(F,/8&Ey.{&F9/'&GF3'&FW.y&Eo.g%Fd/,%FA/3%F_/<%Fb/O%Gh3E%FQ/7$FU/Q$Ey/>$FH/($GX39$
Highland Scytheclaw|(G02l(GE2h&G:0:&Fk0J&G63'$GP3?$G?30$GY3[$G`3R$FL0V$
Highland Strider|(Ki/Y'K:1Y'L2.k&M:2f&Kv3A&KP0A&LS.b%Kv//%Kv0W%Km3q%Km1W%Kh4+%L(3i%Kp1D%KJ1j%L/.w$KG0>$K'1($Kp/o$K2.Z$L03=$LJ0O$M83($K}3X$KH0Z$Jm0z$K`1O$KK1R$Ka1e$Ka/*$KU/S$J419$Lm.c$L83H$KV/D$Ju1:$J;1*$Jm.{$K>.m$KU/2$L%.j$K$1Y$IW1^$K6/>$L(3u$K>05$Kh/1$K/1v$K_0G$L23^$K,0i$JI1g$I71L$L42O$Kr0j$KW3f$K72&$Ka/o$L/3+$K51k$
Highland Thrasher|(L81d'Jl2c'Iw1n&J721&J11k&L02+&KL3{%LD1z%JW2T%Jj2P%J)2'%KE3g%K:3M$Iz0.$Jt3u$Ky1V$L/1z$J5/K$L'1m$JW0;$Is1^$KW3k$L&1C$LY2($J)1v$Jv3a$Jo3k$J52^$L:1+$LY1^$K@3t$L%1y$K#3Y$J)/n$KG3W$L21J$J=2R$L@1B$LF2.$LZ1i$J81^$Kp1f$J;2;$J72%$Je0?$JJ2B$K<3[$
Highlord Darion Mograine|DV%(H$
Highlord's Nemesis Trainer|SV%(H$
Highvale Marksman|FOf0D(O[0Y&P(0A&Om0d%
Highvale Outrunner|FOK0W&OX0-%P#0-%OJ0:%OI0H$Og03$P.05$
Highvale Ranger|FOb0M'Oq0c%P&0R%Oi0B$
Highvale Scout|FOY0B'OV0Q&Ox05&Oa03%OS07$
Hillsbrad Apprentice Blacksmith|FMF8J(MP8O$
Hillsbrad Councilman|FMW8X(Me8_%MB8F$MX8H$
Hillsbrad Farmer|FMm8N'Mc8*'N'8B'N'8T%MK8.%Mq81%N$89$Mt8[$M=8/$MB8:$MX8:$
Hillsbrad Farmhand|FMc82+Mu8V(Mq8/%Md7}%Mm8L%N$8H%M^8;$N$8>$
Hillsbrad Footman|FMW8M&M@8#%MD8^%MQ89%Mu8@%Mh8F$M:85$M78B$Mf8a$MN8Y$MF8@$
Hillsbrad Foreman|FLf8b'L{8_%LV8o$Lr8P$M#8J$Lh8Q$
Hillsbrad Miner|FLe8i-Lo8X+Lw8M)LZ8P)M%8H%M'8h%L_8s$Ll8G$Ls8l$
Hillsbrad Peasant|FMD82)Mb8V&MK8)%M=8;$MQ8[$MH8R$MZ8-$
Hillsbrad Sentry|FLP8o(LH8w$LU8}$
Hillsbrad Tailor|FMM7}%
Hired Bodyguard|F&/9P%
Hitah'ya the Keeper|FLs-U$
Hogan Ference|F0z5/$
Hogger|G2?:($
Holdout Warrior|G@M3N$
Hulking Mountain Lion|(Q_6=&R$6E%O77$$Nl8)$NQ7V$PT4Q$PN4=$Qw7E$PV57$Nl7C$PF4Y$P(3v$P43z$NF7E$Q{7O$R&6w$R+6Q$Ns6^$QT6)$O$7($O26t$Op3u$Pc4($R;6u$
Human Skull|UTA/2+
Hungering Dead|AV;87*VE7}%VE8/$
Hungering Wraith|ASn1X,Sf1s(Su1k&T(1a&Sp2*$
Huntsman Radley|FU_2H$
Ice Claw Bear|(>o9o%>-6v%?V9P%?}8)%>66R$>>56$?>4.$@H8{$@*95$@`8O$@09@$?25/$A=7_$>i9b$?v87$>I4A$>L91$>w9O$?C8u$?09O$>M6F$?^8G$A48W$?49;$?b9q$?}5T$@&9C$@p8/$@W8h$A@7=$?#6E$>d4t$@69+$?Y8t$?N27$@/80$A38C$A&8[$?^9`$@#9O$@#6;$@:7{$@g90$?R2z$
Ickabod Pimlen|FS?9,$
Icy Blue Mechanostrider Mod A|P?Q6R$
Imelda|F6:;R$
Incendosaur|(<m4J&<T4?%<L40$<d48$<(46$<Y44$<P4[$<<40$<^4T$<.4-$
Inferno Elemental|7;*4)$:K5N$:{5Z$;A4u$;p5I$;74r$
Infiltrator Hameya|AXY*@$
Initiate Amakkar|F<&22$
Initiate's Training Dummy|PV'(M&
Injured Argent Dawn Infantry|FV[,x&
Injured Stockade Guard|F6/:Z)
Insane Ghoul|A/g4L$
Ironback|,OY*v$
Ironjaw Basilisk|()K6b))F6r()W6z')b6d')Q6X$)h6r$
Ironpatch|F$D9*$
Irradiated Invader|F@W:`$@F:e$@o:A$@_:O$A$:D$
Ivar the Foul|AR_;z$
Jabbering Ghoul|ASp4}$
Jade|11?-K%
Jade Ooze|UP+-O,P(-_(P?.m(P:-L'Ov-T'P)-C&Or-M$P5-X$PE-K$O_.H$P).x$P1.[$PA-B$Ob.T$O@.I$P,-8$PB-a$OJ.Z$P6-g$OA.8$OM.B$
Jade Sludge|UMa-#*Mk-.'
Jaguero Stalker|(%97n&%L7g%%[7h$%l7q$$o7Y$%W7s$%u7U$$y7{$%R8#$%08#$$t7k$
Jailor Borhuin|FP}5P$
Jailor Eston|FM[4,$
Jailor Marlgen|FMd4-$
James Clark|F4)4v$
Jamie Nore|FUY9.$
Jamin|F4M2+$
Janey Anship|F5N:g$
Jarquia|F1J+m$
Jay|F4%4a$
Jenn Langston|F6A9I$
Jesse Halloran|FDY67$
Jezelle Pruitt|FT/8b$
Jimmy|F5v:6$
Jimmy the Bleeder|JOZ5r$
John|F4F8.$
Jon-Jon the Crow|A)&8<$
Jose|F4G8-$
Joshua|F4:8`$
Joshua Maclure|F2X8N$
Junder Brokk|FD65w$
Jungle Stalker|(*p8a%)I:B%*48z%*#9A%):9[%*08l%*D8q%)::G%*$92%*l8T$)*:H$*:8f$*K8A$)>:9$)u8y$*(9`$)N9[$*'9M$)-:,$),9r$){9($)b9N$)49j$)r9O$)k9E$*U8b$)E9V$*99+$);9t$*X8@$)X9S$*)8u$*09D$)H9f$
Jungle Thunderer|(+s73%*y5o%*l6*$+o6D$+T6p$+45b$,B7'$+n6g$*u6Q$,&6x$+o6S$,177$+-62$*e6U$+e6:$+U6_$*c5{$+45t$+z7%$*d5k$+%5c$+K6y$+U7%$+L6f$*m5t$+C7%$+h6L$,/6m$+x6L$+E5b$+y6m$*t64$*s6C$+26:$++6B$+B5s$,$6T$+q6x$,17&$
Justin|F6^:,$
Justin Boehm|F7*<($
Justine Demalier|F5z:,$
Juvenile Snow Leopard|(>A8%&>I7B%>T7+%>R7k$>Y7N$>H7p$>H7Y$>87g$>D8=$>C8K$>g7G$
Karen Taylor|F4e2#$
Kargath Grunt|F<-1y%<*2.%<92#$
Karlee Chaddis|F5r:G$
Karm Ironquill|F?m/f$
Karrel Grayves|AT[<5$
Kazkaz the Unholy|F1W-&$
Kazon|J6A1_&631U$
Kegan Darkmar|FNs9-$
Kelsey Yance|F&?9O$
Kenata Dabyrie|FL40*$
Kendor Kabonka|F6V9D$
Kersok Prond|FD35{$
Kevin|F4$4_$
Killian Sanatha|FRB>2$
Kim Bridenbecker|F4V9/$
King Bangalash|)+#7b$
King Mukla|(%274$
Kirith the Damned|2/(.3$
Klaven Mortwake|F/G9r$
Knaz Blunderflame|F+'5C$
Knight of the Ebon Blade|BUn(;*U}(3*V*(L(Ui(L(V<(C(V)(^'Ux(Q'U_(4&V,(>%Us(C$V+(h$Ue(.$
Kobold Digger|F2{<G&3+<?&2k<H$
Kobold Geomancer|F4g6=&4h6_$566a$4m6R$5*6Y$4^6G$
Kobold Laborer|F6Q7v/6f7e)6_7p(6F7y$6f7o$
Kobold Miner|F368Z1546_+3A8c(4d6?(5*6Y%4}6^%4k6H%308f$3.8S$3B8V$4o6T$4K6E$4x6M$4R6L$4R6<$4i6[$4^6T$4T6_$4S6x$4c6g$
Kobold Tunneler|F3-8o/338Z*2y8p(3$8e&2x8}&3B8_&378{%2g8x$3>8p$3;9,$3'9-$
Kobold Vermin|F6,7s36(7Y+6,7f(6.8$'
Kobold Worker|F6?7}2657j+6%7W+6-7{(6A8,%6/7W%628%$6>7f$6?7p$
Kogan Forgestone|F?47+$
Kor'gresh Coldrage|FI)09$
Kovork|JK^2F$
Krethis Shadowspinner|,S-=p$
Krom'Grul|F8I0v$
Kundric Zanden|FLW6v$
Kurdros|(N63d$
Kurmokk|,'a8T$'L8#$'q8=$'49#$(L84$'g7g$';8l$'a8?$':8P$'n7y$')8l$
Kurzen Commando|F.@6<*.@6V'.K62%.E6'$.J5p$
Kurzen Elite|F.A5a).O6%).T60$.:5o$
Kurzen Headshrinker|F.G5t&.M66%.=5t$.B65$.H6,$
Kurzen Jungle Fighter|F..6Z).<6L&-p6:&-x6R%-x6G$.'6,$
Kurzen Medicine Man|F.16Z,-x6L)-x6^&.16M$.162$-x63$.J6_$.G6)$
Kurzen Mindslave|F)y5z$
Kurzen Shadow Hunter|F.`5k%.Y5Y$.q5T$.m5a$
Kurzen Subchief|F.U5b*.l5`(._5j$.m5U$
Kurzen War Panther|(.06?%
Kurzen War Tiger|(..6=%
Kurzen Witch Doctor|F.P5y(.Y6'&.I5^&.95k$.=5[$
Kurzen Wrangler|F.-6>'
Kyle|F4&4_$
Lady Sevine|3/-0t$
Lady Zephris|JKA5L$
Lake Creeper|7QV8s(Qe8h%QN8z$Qh8p$QK8p$Qb8{$
Lake Frenzy|UQO:y$PW9H$QP:f$PQ9Z$Q^8B$Pr8{$P_:>$PP9n$Ra8n$Q{:s$Rb8L$R^9($Qo8+$RM7r$RZ9Z$RE:Z$QK8<$Ri94$Pl:O$PR:-$RN:1$RV9z$R%7{$Q@:i$RE8[$Pd9.$Rp9W$Rh9E$Qh:x$Q)8`$
Lake Skulker|7Ph9L%Pe9j$Q$9N$Pt9D$Pk9v$Pk9b$Q,9g$Pu9U$Q%9D$Pz9b$Q(9Y$
Lake Thresher|)4C1&$4%17$
Lakeshire Guard|F4m2K$
Large Crag Boar|(?Y6a&@/7,&?:8+%?P7}%?U5W%>e6a%?k7,%>H6B$>}4K$>n8Z$>r4b$?08A$A97<$>36P$>z8@$?@4($>(6m$?Y7_$?,85$@@7X$?_8&$@M7A$?^7s$A27_$>U6O$?,5M$?:89$?@4<$>v8J$?16C$@m7A$>q5)$>u6R$>{56$?}6D$
Large Loch Crocolisk|,@_.%$@6-v$
Large Vile Slime|UUV1h$
Lashtail Raptor|(,H9)(,u7_&,L8i%,_7T%,W9*$,.81$,d8e$,@7U$-#7N$,07W$+w7l$,H8[$,l8m$,@8f$,c7i$,78K$,&7c$,A8T$,v7h$,%8,$,97^$
League of Arathor Elite|GKW1-'
Leech Stalker|(Cy0e'D+0U'D(1e'D(10&D#1%%Cm0v%Cd0h%D=1>%D)1J%Ci0L%Cy1c$C{0p$D11=$D$1<$CY0X$D91U$D<1i$Cl0W$
Leech Widow|,D=1^$
Lenny "Fingers" McCoy|F6D9Y$
Leona Tharpe|FSf9A$
Leper Gnome|F@Y9Y-?y9y,@>9{(?{9i'@(9_&@[9O%?m9p%@Q9j%@b9g$?z:)$@.9z$@69j$
Lesser Rock Elemental|7<60t'<'0r&<?1(%<N1L%<R1<%<?13%<@1C$<01'$<10f$
Lesser Water Elemental|7,L:l),I:[&,`:x&,A:z%,Y:i%,@:h%,Q:y%,H;%$,P:R$,W:Z$,Y;+$
Lethon|0Q2,u$
Lieutenant Fangore|F50.t$
Lieutenant Karter|F629J$
Lieutenant Sanders|FV35e$
Lieutenant Valorcall|FJb3)$
Lindea Rabonne|FLM6f$
Lisa|F4F8-$
Lisan Pierce|F5O:g$
Living Decay|UU2*$&Ts,@%Tb,;%US)_%U?)X$Ta,G$U$)}$T{+n$Ti+y$Ts*2$Tw+z$Ti,Q$U5)f$UG)q$UA*-$U`)f$T_,,$
Lo'Grosh|JPl6E$
Loch Crocolisk|(@@.7(@8.J'?Q.<'?D.F%?y-m%@,.C$@L.[$?W-g$A&.)$@C.&$@,-x$@P.=$A0.0$@[.0$?;.&$
Loch Frenzy|(AQ.I'A@/7&AD.s&A-/.&AD._%AM/4%A5.E%AS.X$@z.5$AA.N$A&/;$@r/)$@m.3$@t/8$
Lohgan Eva|F104q$
Longsnout|(3;:=$3<:($33:2$3$:A$2r:7$3&:%$
Lord Aliden Perenolde|FRQ7G$
Lord Captain Wyrmak|/1v,j$15,h$2#-M$2;-&$2%-W$1+,i$0k,}$2*-,$1f,b$1I,Y$2$.-$1n,t$24-3$1A,d$1m-t$0k,r$0c,`$0k,S$
Lord Condar|,>j,j$>3-f$>D,S$>W,k$
Lord Darkscythe|EWH/6$
Lord Falconcrest|FJ333$
Lord Gregor Lescovar|F7C9I$
Lord Malathrom|E1}9'&1r8j%1y8w$1p8a$
Lord Maldazzar|JR'2r$R73I$
Lord Sakrasis|J'g9M$'l9E$
Lordaeron Citizen|AT29&6T18t+T;9+%T(8p$T(9-$T:8q$
Lost One Chieftain|J2f-}&2m.*$2k-n$
Lost One Cook|J2f-u'2d-f$2^.%$
Lost One Fisherman|F2E.K%2D.m$2A/.$2%/2$2M.+$2=.b$2P.=$2C.>$
Lost One Hunter|F2Y.8(2a-x&2G.D%2Y.F$2c-i$
Lost One Muckdweller|F2..A%2U-z%2I.5%2g-p$2U-j$2?.A$2a.0$2q-w$2x-p$2L.%$
Lost One Mudlurker|F2B/#$2?.k$29.Y$2O.}$2P.h$25/1$26.e$2K.Z$
Lost One Riftseeker|F2c-m%2k-y$2`.%$
Lost One Seer|F2m-g$2e.($
Lost Soul|EV&:*$W&:c$VP:u$Uk:,$
Lost Whelp|-E5/a%E,/C%Do/=%E+/U%Ei/}%F'0&$E`/v$EL/q$EL0'$Dz/5$FD05$Du/+$F$/p$Ew0#$EA/s$Dw/K$
Lucian Fenner|FS#8b$
Lumberjack|F0z;T$0k;S$0p;K$0s;_$
Lupos|,1x89$2)5:$2*9/$2/7f$2(5e$1v8'$215v$1u8G$2&8W$2)9%$237s$2-82$2:5{$2(8q$2(5P$1{8h$
Ma'ruk Wyrmscale|JC*1T$
Madison|F4b2($
Maggot Eye|AW>9F$
Magistrate Burnside|FM^8[$
Magma Elemental|7;G4$%:N5/%;y4x$<)4b$:S5H$;e3q$:S3b$;35N$;R48$<,43$;c3{$;i4,$;p3q$;F3m$:{5K$<%50$;V4*$;=4k$;H5o$:I3m$;}3q$;+4L$
Magma Lord Bokk|77p4X$
Magosh|J>m-0$
Magregan Deepshadow|F=J/_$
Magronos the Unyielding|J.U0E$.C0<$.60R$.O09$.*0F$.%0<$.F0H$.80F$.Q0-$.S/w$
Mai'Zoth|F+z5%$
Maiden's Virtue Crewman|FCv6R&D,66%D,6%%DI6Z$C{6I$DC6P$D<62$D'6X$DI6?$
Malformed Defias Drone|F/C9h$
Malfunctioning Reaver|;8P0($7t0G$7r03$9G0z$9=06$
Mallen Swain|FNt5c$
Manahound|3-&0h%,O0{%-[1?$,90^$-11J$,91$$,/0}$,e0j$-;0_$-M12$-/0W$,v0y$
Mangeclaw|(@O2L$
Mangy Duskbat|(Tt<H&Tn<.%T9<I%T`<F%T[<-%U&<T$TS<D$T{<*$U,<5$TF<F$T^<U$Tv<8$TA<S$U*<G$TI<3$
Mangy Mountain Boar|(>y-x&>G.S%?0-f%>p-^$?>-X$?[-`$?g-R$?<-c$>z.6$>S._$>m/)$?$/z$>c.k$?n-`$?3-x$>I,R$?X/W$?9-O$?<-m$?*.($?F/C$>O,k$>{-S$>o.'$?3-Y$?#/3$?S,l$>a-J$
Mangy Silvermane|(O^1o&OK1`&O'1Z%O21O%O423%OR1S$OW1y$OD1o$OA1K$O62'$OI19$Oe1g$O81d$Oe1L$OL1D$
Mangy Wolf|(3c9h+4@7Q(4Q7*'3T9s&4F93&4J7e&3L9H&4#7{&3N:N&4A8s%3a93%3q7Z%4l9O%3p94%3l7P%3{8/%3z9^%4)97%3^9A%3s7&%4?94$3k9X$3k9w$4_9D$4V78$4I77$3P99$4C8M$468z$3v9-$4'9s$4n81$4^7j$4V9=$4@9&$4%9L$4O6u$4`8U$4M9'$3l7/$3G:A$4P7C$4a8;$3t9k$3k7?$3t7I$3r76$3W:T$3v7i$4L8H$449;$4q8J$3Q:)$
Maquell Ebonwood|FT?<m$
Marcel Dabyrie|FL(0>$
Marez Cowl|FJ?2m%
Mark|F4:8`$
Markus|F4a9<$
Marla Fowler|FS{9C$
Marsh Flesheater|F/k-r&/L-?%00-x%1J+m%/o-i$0$-r$0@-a$0>,9$0%.'$0+-_$
Marsh Inkspewer|F/k,R(0e+{(01,:&0D,2&10+k&1C+j&/Z,[&0}+k&/u,K%0+,E%/v-j%1R+l%03-l%0p+z$0Y,($0G-Z$/f,c$0#.&$/>-E$02-y$/y-`$07,-$/N-O$
Marsh Murloc|F/},C'/Z,V%/},O$/p,R$04,?$
Marsh Oracle|F/v-w(1)+l%0(.$%1N+k$2D+p$05-r$0=,4$
Martine Tramblay|FTn8L$
Masat T'andr|F2@0;$
Master Digger|J3)<:$
Master Kang|FN{3p$
Master Sergeant Biggins|F6.9N$
Master Wood|G6=95$
Master's Training Dummy|PA*5&%6+9=%T,9:$
Matt|F4C7{$
Mattie Alred|FSu92$
Maury "Club Foot" Wilkins|A)-87$
Mechano-Tank Attack Target|F?R6@%
Meghan Dawson|F7.<)$
Melia|AR41'$
Melris Malagan|F5z:,$
Menethil Sentry|FDK6&+DI6^&E#5f&D#6X&D^5r&D36+%DF60$DT6,$D>5y$DJ5s$D-5l$DN66$Dk6<$
Mesa Buzzard|(J+1d$J02D$K,3m$Im0c$J/2-$Jp0.$LU1n$L817$It/U$JJ2B$L$1H$I{0'$J50=$Lo1}$
Meven Korgal|FT)<7$
Micha Yance|FLo6s$
Michael Corpora|F7.<*$
Mikey|F5v:6$
Mindless Zombie|ATH<Z,TZ<w*TN<k)TL<y%TH<K%TU<L%
Mine Spider|(5C6Z*5;6g$
Miner Grothor|F>r3g$
Miner Grumnal|F>s3i$
Miner Hackett|FLY8P$
Mirador|(V[1<$
Mire Lord|72A1[$
Mirelow|;Fh42$G&4v$Fi4t$FJ5?$FG55$FE3z$G(4f$FJ4n$G04x$Fo51$FS51$F^4`$FZ4H$F14c$F04J$F@4h$Eq4'$FT5&$Fy4V$Fs4C$FS4'$E{46$
Miss Danna|F5v:6$
Mist Creeper|(R{=w/S,=s)Rp=t%
Mistvale Gorilla|(->7o%-.7n%-F7`$-37d$-<7}$-,7W$-+7z$-27P$-;7W$
Mith'rethis the Enchanter|HMS,p$
Mithras Ironhill|F729+$
Mo'grosh Brute|FAE,e&AO,F%AT,V%A7-9$@z,j$
Mo'grosh Enforcer|F@c-@%@j,s$@X-J$A#,p$A)-C$A9-T$@z-#$A9-#$A--6$A&-+$
Mo'grosh Mystic|FA>-;%@{,f%AR,Z$
Mo'grosh Ogre|F@w-1&A1-7&@l-9$@w,r$@{-_$@Z-;$A),{$@P-E$A2-_$@W,d$A1-M$
Mo'grosh Shaman|FA/-?%AB-/$@b,k$A9,t$
Mogh the Undying|G)y5z$
Mojo the Twisted|J/}0M%0:0l$0)0i$
Mok'rash|=&W:F$
Molok the Crusher|JI70A$
Molt Thorn|;2&0:$1i/p$1{/O$23/l$2A/`$2//G$1Y/q$1N0#$27/2$1H00$1i/V$2@/>$1c0/$2-/{$2+/U$1Y0>$2<02$2$/g$1q0,$
Monstrous Crawler|(21+t$3X,m$1b+f$2F+x$2o,&$/H-3$1:+l$2<+q$1#+s$/J,p$0_+v$
Monstrous Ooze|UF}2$+E</7$F'/V$Dw.y$E[/R$EQ.}$EU/?$Dm/+$E>/C$E7.}$F3/p$
Monstrous Plaguebat|(X+,<%Vh,H%W,/a%W3/y%V_.S%Vz*G$Vi,;$WB)h$W7,j$W'/n$Vx.G$V9+:$Wh+$$X=+g$W0-%$WC*^$W5)o$WQ+N$WH+{$W)._$V^*7$Vx.b$Wh,r$W?+-$W1,R$W`+9$Wi/y$X>,%$Vh.o$W?+I$Wv+/$V},H$VX*w$Wk,M$Va->$W}0%$V,*_$Vb+y$Vt-)$XB/m$Vj.I$X/0#$WN)n$W_*h$VV,G$W},^$VB+N$Wo,[$X#,J$X0/r$W&+9$W^+N$
Moonrage Bloodhowler|FPN:w&MR<P&PI;0&Mn<%%MZ;Z%M5;i$MC<1$MI<'$MN<9$M7<A$MM<k$Mb<9$MC<d$M5<P$Mt<2$M^<'$Mi;i$M&;e$MO;w$Lt;o$M=;S$MS<D$Mg<C$Mo;r$L{;y$
Moonrage Darkrunner|FQl<@(Qj;i'QS;l&Qv<=$QY;a$
Moonrage Darksoul|FP2;7)Q:<w(PI;*&PM:t%Qi=P%Ou;H$QY=R$QZ=?$R%=d$QC=D$QJ<`$Qm=Z$
Moonrage Glutton|FP*;E*Q9<q'QL=7&Or;S&Q[=F&QK<}&Qn<?%QS<S%Qj=7%P4;1%P(;M$Q2<}$QC=4$R%=N$RH<%$QI=M$RA<D$R;<2$Qv=W$QS<o$QX<c$R0</$R4;z$RY<($Qw=2$RD;m$Qu=D$RH<4$
Moonrage Whitescalp|FR0;O,QY;p)Qo;_&R:;H%PV<5%Q%<6%R6;A$Q_;{$QO;l$Pz<@$Q8<?$PM;^$Q(<G$P@;a$Qg;J$P4;w$P);w$PA;z$Pp<;$Q{;c$PR<C$PJ;r$Qw;O$Q^;X$Oz<($P^<-$PT;P$Qk;r$Pg;k$
Mor'Ladim|B1W9@$
Morbent Fel|G1e9D$
Morgaine the Sly|J479[$
Morgan the Collector|F325_$
Morganth|F4[.u$
Morgg Stormshot|F6{9z$
Morris Lawry|F6<:V$
Morta'gya the Keeper|FN6.O$
Mosh'Ogg Brute|F+W7m'+K7y$+U82$
Mosh'Ogg Lord|F+y5&%+Q5J$,*52$
Mosh'Ogg Mauler|F+y5K&,(5;%+p5<$+t5+$
Mosh'Ogg Shaman|F+Y5N',(5E%+w5Q$+z51$+w5@$
Mosh'Ogg Spellcrafter|F,#58'+s5;$,)5@$+T5N$
Mosh'Ogg Warmonger|F+a5f%,;6)%+d5v%+a5X$+o5i$+{5R$+O5i$,865$+V5b$+T5P$+U5s$,'5b$
Mosh'Ogg Witch Doctor|F+T7q&+o7u$+`7b$+M8)$
Moss Stalker|(Rd=r*RU=o'RN=w$RE>&$RO=`$RT>&$
Mossflayer Cannibal|FXa*O&X`*$%X8*o%XA*Q$X(*n$X,+,$X$*x$Xq*@$XR*?$
Mossflayer Scout|FXf*D&XQ*:&X++*%X6+#$XT*J$XB*U$Xq*A$
Mossflayer Shadowhunter|FXs*5)Xg*))X7*w&XP*,%Xd*9%XV*8$XG*G$Xm*H$XC*U$X;*e$XJ*7$
Mossflayer Zombie|ASU/*'Sf.{%SI.}$Sd/1$
Mosshide Alpha|FFk3*$FY3P$FD3Q$Fk2N$FZ2h$
Mosshide Brute|FFY3O)Fk2N(FX2a'Fj3)&FG23%FY3q%FX2o%FW3+$FA3V$FF3h$
Mosshide Fenrunner|FF62*)F51p(Fi1#(DB0%'F92X'DS/W'FI1s&FQ12%FH2O$Da0)$DD04$FL3&$F83/$DC/f$DL/n$DV04$F%4+$F/3F$
Mosshide Gnoll|FC(0^,C9/x)CO/n(C{/`(C10l$C(/o$CJ/C$C-00$CA0-$Cc/z$Cx0+$
Mosshide Mistweaver|FDB0$&F:2Z$CO/o$FI1t$F81o$
Mosshide Mongrel|FC:/y)CO/o)Cz/b(DE0#(D6/e%D<0+$C'0&$D3/U$Ct0)$Cp/P$CY0#$C*0^$DV0$$C704$D./x$
Mosshide Mystic|FFW2h%FB3Q%FY3P$Fj2M$Fi3*$
Mosshide Trapper|FFF22(FB3M'F72(%FP12%FN3E$Fj0}$FQ2E$F33e$F62y$FA3<$F$3a$F33>$F43u$F14)$F;2F$F82V$FJ1u$F#3o$
Mother Fang|,5?6S$
Mottled Raptor|(E84B'D;4P&E:4*&D{4J&EX3m&E>3e%Df4W$E-4h$Dm4r$E&48$Db4L$Dq4b$EZ2o$EQ4$$E[3O$
Mottled Razormaw|(E+3@'E;3,%E<3;%E(32$E037$
Mottled Screecher|(EI3c'DS4O'Dl4D&E,4/&Dz4Q$D54H$
Mottled Scytheclaw|(Du3+&E)3#&E.3U%EB30$Dw3A$EP31$EJ39$E:3K$EQ2}$
Mottled Worg|(Ry;>'Rf;Q'S):g&Rw;&%Qh<I%S);7$S(;#$RM;D$Qg<k$RA<*$Ra</$RP;:$R2<;$Rt:V$Rb;&$R6<'$R&<J$Q{<8$R^;4$Q[<k$Qe<U$S/;D$S7;/$Qv<R$Rm:k$R&<'$RD;r$RE;N$RS<6$RN;#$
Mountain Boar|(@J/c'@:/b&@R0%&AK09%@O/^$@b/y$@U0C$@P/q$A20f$?o0=$@80P$@t0L$@h/S$A)0F$A%00$@D0=$@E/v$AT0_$
Mountain Buzzard|(>C,W'?>,X&>I-+&>T,c%?7,M%>;,N$>w,l$>g,j$?R-+$>y,I$>k,I$>y,Z$>O,Q$>?-;$?^-<$>O,l$
Mountain Lion|(O'7y&Nq7k&Ng82%Nu7{$Nk7`$NW7S$PV4I$OA82$O.7.$P[4;$O>6Z$P.4[$Pd5E$OU84$P63v$Nd7W$NH7?$Na7l$OL8($O-8,$NZ7F$NY8,$O580$NH7N$
Mountain Yeti|FOr8,&Oc7G%OO7W%Of7v%OG7I%P68*$P%8)$OV7@$OE7>$OU7s$OL7j$O_7i$
Mountaineer Angst|FAR.o$
Mountaineer Barn|FAS/'$
Mountaineer Bludd|F@%/W$
Mountaineer Brokk|FAG0X$
Mountaineer Cragg|F@'0#$
Mountaineer Dalk|F@,/k$
Mountaineer Dokkin|FB;0_$
Mountaineer Dolf|F>w7$$
Mountaineer Droken|F?X0-$
Mountaineer Fazgard|F?p/V$
Mountaineer Flint|F@^0=$
Mountaineer Ganin|FA*0T$
Mountaineer Grugelm|FBI1$$
Mountaineer Gwarth|F?z/n$
Mountaineer Haggil|FAd.N$
Mountaineer Haggis|FAd/>$
Mountaineer Hammerfall|FA?0e$
Mountaineer Harn|F?^/k$
Mountaineer Janha|F?z/q$
Mountaineer Kalmir|F>K0{$
Mountaineer Kamdar|F?x0&$
Mountaineer Langarr|F?n/o$
Mountaineer Luxst|FAC0g$
Mountaineer Modax|F?x/c$
Mountaineer Morlic|FAS/%$
Mountaineer Morran|FAF0l$
Mountaineer Naarh|F>>0m$
Mountaineer Ozmok|F?o/s$
Mountaineer Rharen|FBF0c$
Mountaineer Roghan|F?X/u$
Mountaineer Stenn|F?b0+$
Mountaineer Swarth|F?d/d$
Mountaineer Thar|FB=0_$
Mountaineer Tyraw|F>H0p$
Mountaineer Uthan|F@,/a$
Mountaineer Veek|F>g0{$
Mountaineer Wuar|F@-/q$
Mountaineer Yuttha|FAC0c$
Mountaineer Zaren|F>W0p$
Mountaineer Zwarn|FAA0[$
Mounted Ironforge Mountaineer|FCX4?$B:3`$AS3W$A-3O$B33h$
Muad|JV><8$
Muck Splash|7<36G(<06R%<*6=$;t6;$
Muckrake|FPm7L$
Mudsnout Gnoll|FLF5_(LA5M%LS5S%L55P%LH5I$
Mudsnout Shaman|FLC5Y'LN5B%LH5P$LV5S$
Mug'thol|FPH7b$
Mummified Atal'ai|A1y,u/1a,e'1S,h$
Murdaloc|F;3.t$
Murk Slitherer|(1l-4%1k-$%1r-=$
Murk Spitter|(2#,v(1b-#$
Murkgill Forager|F,N8K$,M8*$
Murkgill Hunter|F,K88%,b8P$,k85$,D8F$
Murkgill Lord|F,O81$,D81$
Murkgill Oracle|F,R89%
Murkgill Warrior|F,L89(,c8J',W8H$,V81$,Y8V$
Murloc|F4,7744+7b*4+7))4.7C&447L$3y7S$
Murloc Coastrunner|F3j<I)3h;>(3R<_'3f<[&3W;T%3b<1%3d;c$3b;O$3f;W$
Murloc Flesheater|F4002*4g1E&4.0=%4Y18%3f0t$4E1@$4T0z$440F$4J1/$3h0f$
Murloc Forager|F5R4t.2o5,+4j4r+5G4m)5U5%%5?4o%4v4p%2q5t%2u7*%4_4o$2j56$5d4v$2i7P$3(6[$336U$3&6H$3%6<$2y5i$3(6m$2w63$2r5=$2{5z$504n$3&5,$
Murloc Hunter|F2P=x)0D>1'1,>C'0[>D'0e>.&16>@%0N>0$1.>8$1f>7$2^=q$1l>-$1u>7$2#>/$2#=m$1[>/$0R>Q$
Murloc Lurker|F4d4{*2r5))5Q4x(4l4n'3)5,%2q4l%5J4o$2{54$2m53$2x3x$4X5.$2j4>$2f4N$4Q4w$4{4f$3*4v$2y4w$385.$3(3l$2h4`$3)3[$315%$
Murloc Minor Oracle|F36=N03C=&%3T<[%3g<V%3l<G%3@=S$3_<i$
Murloc Minor Tidecaller|F4208(3n0o'3c0o%420G%4-0.$3}0<$
Murloc Netter|F36=P/3;=,)2q=C(2X=_&35=F$3>=#$3+=O$2{=G$
Murloc Nightcrawler|F47.o'
Murloc Oracle|F0k>1(0I>6'.b=M'/e>/'/L><&/C>2%/O>/%.m=Q$0B>,$0_>4$0S>Q$
Murloc Raider|F3^;Y(3g;B(
Murloc Scout|F4Q0=+4h1?(4Y1F&4a12$4F0D$4K1J$4?0:$4V1'$
Murloc Shorestriker|F3i0m(3m0c$3y0w$3n0}$3z0i$
Murloc Streamrunner|F447Q(4$7J'4?7D&4A7&%3w7U%3u7&$4$6v$3r7I$446v$4?74$4D7b$3v77$
Murloc Tidecaller|F42.n(4K0J'4T0<&
Murloc Tidehunter|F.c=G*/P>7)/d>)&/F>=%/B>,%/V>;$.X=M$
Murloc Warrior|F2/>&+1,>D)2M=}'2w=C&1{>#%1&><%2V=b%14>=$2D>($1[>8$2U=p$1f>.$1l>7$
Murphy West|FDF6'$
Naga Explorer|F'i9T&'a9c&($9o%(+9d%'P9R%'^9R$'h9q$'Y:;$'{9d$'t9z$'X:)$'b:/$'Q:3$'`9z$'i:8$(#:*$
Nagaz|FRR7G$
Namdo Bizzfizzle|FA':C$
Nancy Vishas|GQT7z$
Nandar Branson|FLc6c$
Naraxis|,1#4'$
Narg the Taskmaster|J3E8[$
Narillasanz|/On4`$
Narnie|(4n23$
Nathan|F4e2'$
Navigator Rian Trost|F7-;}$
Necromancer|FWj.f%X=.c%W&-[$Wx-?$W0/.$X*.N$
Nefaru|J/05l$/;5w$/J4{$
Nerrist|F+i8b$
Nerubian Overseer|CW&15$
Nethergarde Analyst|F/O.Q%/}.G$0..Z$/`.b$
Nethergarde Cleric|F/}.A$0*/'$/t.{$/^.O$/R.r$
Nethergarde Elite|G/}.e&/^.S&/y.W&/U._&/n.E%
Nethergarde Engineer|F0n.'&1&.F%0[.8%0J.+$0R-z$0u.F$0m.w$0O.;$0d.m$0E/L$0k.f$1'.u$0X.a$0Q/I$
Nethergarde Foreman|F0l/+%0@./%0l/I%0^-{%0x.E%1$.z%0X/C$0R.o$0K-y$0[.w$0P.T$1(/2$0L.E$03/=$
Nethergarde Miner|F0d.S*13.})0K-v)0I.c)0=/?)0l.`(0V.x(0u/@(0e-t(0d/R(1&.W(0t.6(0F.J(1).m'0k.D'0R.)'0r/*'0H.8'0A/O&0P.U&10.L&1(/=&0t.p&1(/,&1%.)&1*.9&0e/:&0I.t%0t.P%0g.y%0?/W%0s-u%0X/E%0S/*%0S/Q%0+/7%02/^%0d.1%0`._$1#.e$0s.A$0;.N$0l/4$0r/H$0A-t$0`.%$15.p$0Z/>$0^.B$0u.%$0W..$0e/+$09.*$
Nethergarde Officer|F/`.Q&/p.[$/^.d$
Nethergarde Riftwatcher|F/d.Z$0$.E$
Nethergarde Soldier|F/[.y//j.b+/l/#)/v.y'0*.O'/g.p&/k.R&0(/&&/V.q%/e.C%/L.g%/u.?%0/.{$/?.R$/B.^$/S.H$0'.r$
Nezzliok the Dire|F.0:B$
Night Web Matriarch|(Ty=p$
Night Web Spider|(Tm=`0Tr=u+Th=l'Tm=R%
Nightbane Dark Runner|F/z5^.1A6%,/Q5X*/V5z*0m5h)/_5i(/a5}$/p5a$/s5P$/^5W$195u$0}5W$0t5Q$1A5i$1J5u$1/5W$1-6)$1*5N$
Nightbane Shadow Weaver|F0%5b'1&5x%/l5T%1t68%/i6'%/t5^$/o5m$0e6+$/e5s$1K5a$1R5l$/W5b$1+5b$185d$1s5v$1[5r$125l$0i5v$/U5Q$1Q5}$
Nightbane Tainted One|F/H5$(/:5x'/05k&/U5)$/?5n$
Nightbane Vile Fang|F/e5-+/s5+(/;5v'/i57$/}5.$/Y50$/D5q$
Nightbane Worgen|F1s66&1M5S%1j6&%1b5f%1;5r$0q5z$1s5{$0q61$0c5{$0i6;$/u6*$0&5{$185S$2%6-$2%6;$2.63$0a60$/v5q$0Y5r$1o5q$1B5X$2#5u$0{6'$
Nightlash|AR*<b$
Nimar the Slayer|JIZ/8$Is.X$J</*$J5.A$
Nina Lightbrew|F/q.H$
Nissa Agamand|AVn:R$
Noboru the Cudgel|F2..B$
Northshire Guard|F5K8*&5=83%5@8%$5C8@$
Northshire Peasant|F5t7U%5i7Q$5_7Z$5T7e$
Noxious Plaguebat|(U`*M&V*,6&U7*J&UA,X%T}*_%U**{%U,-+%Uy+k%Tq-2$UI+=$UP+g$Uw,%$U:*.$UG,L$TN*1$UG,=$U@*$$Uc,C$Th*x$U3,Q$U;+u$V+,#$U:,e$UB+F$U:*b$UL+N$U%,^$T_)6$UQ+'$U.,h$Ul+N$U4,<$U0,t$Uh*'$TR)O$UY+a$Tr,c$U$-%$UH)a$U6+7$Uk+t$TV*T$Ul*?$UI*i$Up,W$UH,e$U2*j$U^+F$UK)y$UR,e$
Nurse Lillian|F60:Y$
Obsidian Elemental|78w12$8}0y$7f1f$7o2U$771>$910q$890o$
Obsidian Golem|P=E/[%=S/Q$
Obsidion|7<a4f$
Ochre Skeletal Warhorse|AUH98$
Officer Brady|G6S9e$
Officer Jaxon|G5x9p$
Officer Pomeroy|G62;,$
Ol' Beasley|F6A9U$
Ol' Sooty|(>k/L$
Old Cliff Jumper|,O<2R$
Old Icebeard|G>z8&$
Old Man Heming|F%{9^$
Old Murk-Eye|F.h=O$
Old Vicejaw|,O[;a$
Omgorn the Lost|J5N.S$4W/m$
Ongeku|F2g-g$
Opus|(9p2)$
Or'Kalar|FJ/3x&I}3p%J53e%
Otto|FJ331$
Outfitter Eric|FAY5>$
Overmaster Pyron|8:N5l$
Overseer Maltorius|F<44l$
Overwatch Mark I|PN)6=$
Pa Maclure|F2Y8K$
Pack Mule|(UU);&
Paige Chaddis|F5r:G$
Palomino|(W56P%4.8J$Da6:$
Panther|(.(6?%-x9$$.&9M$-_9;$-m9L$-C96$-S9#$.$9+$-a9M$-D9D$->9P$..93$.59<$-S9F$
Pat|F5v:5$
Pathstrider|FXK,4%X_,4%X;,I$
Pella Brassbrush|FA?5b$
Pithwick|F@w5H$
Plague Lurker|(T72`%Tq1f%TR1@$Sg2;$TT2`$TE3($T`1<$TS1Z$TV2p$TG2^$Tm1R$T52=$TO1n$S[2_$TM2>$Sd2V$SR2j$T82)$Su2U$TL2i$T^1s$SY2r$Sv1I$TM2z$TJ2($T11D$SS2{$Tq1G$Th2q$Ts13$
Plague Monstrosity|7V3,S$VC,Q$V%,P$V>,G$W9*+$
Plague Ravager|7St+R$Sw+G$S}*u$T5+N$T$+M$Sq*n$Sl+=$Sl*w$S{+[$T#+>$Su+#$
Plague Spreader|A1^8l,1h8b&1c9H&1T8q$1Z8b$1}8y$2%8n$1a9>$1{9.$
Plaguebat|(T_.z'T1+t&TZ.1%T/,@%Sj-M%SX.S%T'08%SK+@%T^-&%Sv,T%Sz*R$Th-M$U//-$SR-D$T5,0$TY,k$T`-D$Tx-Y$TM.D$R{/6$Sk.V$Tb03$T@06$Th.I$T/0V$To/}$U</c$T_0&$Tx/I$S=/1$T<,($T{0>$TP.($Tn-c$T2-7$S@/A$TF0+$U+/e$T+/y$Sn0&$Sk.E$T(0G$To.r$T=.7$Ts/($T{0,$U..`$U10B$SV/D$S`)y$S%/H$To..$Tk.b$Sb*3$Si-6$Sx/s$SQ+I$S[.G$St,*$S[-M$
Plagued Swine|(WD0L'W<0,'WD0)%W[0>%WU02%WG0V$WN0L$WM0+$
Plaguehound|2TU)l%U4)e%U;,=%Uo,)%Ta*v$Tf)t$Ud,`$To)b$UB,0$T_)@$TT)<$UW,:$Uq*'$UQ,%$UO+p$UX,.$UP*o$Ud+($UB*<$Tq*k$UD+%$Tv*F$Tf*j$U7,k$Tx)U$U/*Z$U7-#$UD+a$TP*B$UQ*X$
Plaguehound Runt|2Tu/g&U(0G%Uo16%S}/q%TA-0%T&0<%Sc+e%U%-H$U:07$Sx-7$U/00$T}/r$US0u$V-1.$TG+0$U0//$Sp*I$Sz0K$T/0,$TR/y$T:,7$TQ/I$Tb-9$Sj..$T%0%$U//U$So*7$Sw+j$TU-N$S^.R$T?0Q$T#0b$Sz/Q$SD/D$Tv/;$U@.Z$T+,<$SM-0$Sk.c$V_1H$TW/B$Sv*R$T6,X$
Plains Creeper|(K8/S&K34%&Jo.f&KB.e&JI1U&K6.f%L60y%KJ.A%JW1[%JO0x%L40h%Ke4,%Jb1J%J915%KL.X%KW4&%Jo.s$L)30$K-1g$Kq11$Jw3l$LA20$Jy.V$Im1j$J&1`$Kg/M$Ky/Z$Je0x$L53q$L8.k$LE0F$K;/e$L.1R$Lt3.$K&3d$L80O$Ib1S$L=2r$M82y$JL0d$K{1;$Jw3T$L'/C$KN.p$KA1X$KV/w$K-3Q$L'3I$KM/^$KB.O$L33e$Ka/;$L81o$L)0`$LB.i$LJ0=$L10X$K=/&$Ip1@$LB/v$
Porcine Entourage|(385k%
Practice Target|PSv9,$
Primitive Owlbeast|FOw/0&O:.l%Ot/V%O(.e%O:.{%P'/T%OD/V%Nz/+$O`/O$O#/j$Ne/`$No.H$OT.7$On/J$NN/7$OJ.n$OE/B$NT/^$Nd/B$Nq/s$NU.1$O+/H$O(/<$O+/)$P,/=$Og/5$O$/Y$OW/[$No.{$O3/0$Op/?$NS/E$P..6$N}.:$Nt/_$Oe/G$
Prince Atherann|BMe<V$
Prince Galen Trollbane|FJb2x$
Prince Keleseth|BMb<U$
Prince Nazjak|JHP3q$
Prince Theraldis|BMb<T$
Prince Valanar|GMd<S$
Princess|(385l$
Private Merle|F.p7[$
Protector Bialon|F13;A$
Protector Deni|F0h;G$
Protector Dorana|F0j;3$
Protector Dutfield|F10;6$
Protector Gariel|F1/;?$
Protector Korelor|F0n;E$
Protector Leick|F0l;G$
Protector Weaver|F14;8$
Protector of the People|F0s;X$0e;.$0g;V$
Prowler|(3/4d)3@4d'4I4r'445S'4I4;'3@4(&3y4)&2x49&3-4'%3%4l%3@3d%4;41%5n5G%3L54%5h5g%5}5E%3i3y%5k5*%5o59%4H5$$3F4X$4T4L$2z4V$5t5b$3E3v$5[66$3V5&$6$5Z$3X57$5j5T$3B51$5g4s$4<4$$5P6,$4=5-$3(3k$3g4F$2x4H$3e44$3z3v$6%58$3K5'$384p$4N4W$3A5#$2p4N$3S3n$4/4,$3L4r$
Prynne|FAx58$
Purple Skeletal Warhorse|AUH99$
Putrid Gargoyle|ASi.9$W{-O$S{,d$UA+h$Sf-6$Tm/}$U3)W$T#/p$UX*>$X9-l$T{)N$T/0S$XK/H$S0/?$Tz0:$T3-J$UG,a$WN./$UQ+C$WD-Y$SQ+,$T^-&$TU/H$UV+d$T7+r$XP/Y$TN.,$WK/>$S{+f$Ut,?$
Putrid Shrieker|AWf*r$Vi.w$WZ+*$W*/u$Wi+N$W$.T$
Putridius|CS-3Z$
Pygmy Venom Web Spider|(2Q5V&2e6P%0c9t%2X7)%0P9y$0l9g$2N43$2Y5J$2M5@$2?7W$189y$1/:)$1y9d$0'9t$/n9_$0G9h$2K50$2R4x$0s9x$1A:)$2%8L$2A7n$1)9}$0X9p$/u9h$2V6$$228)$0?9z$2$8o$079j$0G9r$
Pyrewood Elder|FMp<d(Mt<F%N,<d%Mp<k$My<v$N(<V$
Pyrewood Sentry|FMy<s)Mu<I'N*<c&Mn<_&My=$$Mx<f$
Pyrewood Watcher|FN%<l'Mk<`&N&<E%N$<^$Mp<j$Mz<S$My=#$Ms<K$
Qiaga the Keeper|FN7.P$
Quarry Slave|F9u5k):55L)9o5a':-5?':)5k'9q5Q'9z5?%:-5U$
Quarrymaster Thesten|F>u3g$
Quel'Lithien Protector|FXM,C%
Rabid Crag Coyote|(<d-G&<e-:$<p-Q$<W-O$
Rabid Dire Wolf|(1{9/&1z8,%2%9W%1g9l%2)9K%2;5R$0?9q$1u9I$0O9j$2/97$1(9u$2,7}$2/9,$267a$2.8x$/t9a$2P5Y$2F5P$2-7j$0k9p$1r9%$2I6C$2>7X$1r9`$2I5y$2N6L$1B9w$
Rabid Shadowhide Gnoll|F4b/4(4J/D&5$/E$4;/A$
Rachel|F4f2,$
Ragged Scavenger|(U'<H&TO<6%TP<'%U)<4$U0<?$To<A$TB<N$TX<A$TV<N$Te<6$Tu<.$Tt<N$U0<,$T><B$Tg<+$
Ragged Timber Wolf|(<y9Y'='9:%<e:2%<n9T$<V:)$<e9y$=#9k$<o9F$<f9O$<f9_$<X9q$
Ragged Young Wolf|(=+9E.=*96'=19.'=$9N'=49@&=69R&==9I&=J9f&=.9'%<x9=%<j9?%=R9'%=U9j$<e:;$=E9X$<h:+$<x9,$=H8u$='9f$<f9p$
Raging Rot Hide|AQq:94Qj:@$
Ranger|FXI,;'XW,8&XT,L&XB,L%X8,K$
Ranger Lord Hawkspear|JXM,C$
Rann Flamespinner|F?s/n$
Rartar|F17/&$
Rattlecage Skeleton|ATd<n(T[<W(Th<b'TF<P&TS<b$Te<x$Tq<j$
Rattlecage Soldier|AV7:X)VZ;&&Vm:V%V2:G$VF;5$V`:Z$W#;#$V3:u$VM;&$VQ;<$Vp;#$V7;%$Vh:l$
Ravage|,.f0C'.V/%%.f.w%.^0H$.i/'$.g/5$.h00$.Z02$.a0#$
Ravaged Corpse|AUL:2'UU9y&Un:3&U&:'%Tn:8%V%:5%U4:X%U@9u%Uj:$%Uh9k$U>:'$U'9h$UH:@$U,:7$Tg:'$Tr9s$U>:H$V*:#$U@::$U#:=$UY:2$
Ravenclaw Champion|AQ2;B&Q6;Q%Px;_$Q+;b$Q9;i$
Ravenclaw Drudger|AN3;9'N$:t&N0;%%N';0$Ms:u$
Ravenclaw Guardian|AN*;*(N0;:(N-:x$N6:}$
Ravenclaw Raider|AOL<W(OC<O'O<<`$OT<E$
Ravenclaw Regent|EN5;2$
Ravenclaw Servant|APw;m&Q(;k$Px;R$Q(;x$Q@;o$Q2;`$Q0;p$
Ravenclaw Slave|AR[;r-RU;d(OR<J(OJ<S%OJ<^%Of<C%
Ravenholdt|UOA4)$
Ravenous Darkhound|2VD61&Uz5X&Uj6?%V(5h$VC5F$V26#$V35I$V)6L$V+5P$V061$V35X$Uo5J$V#64$V#6#$VW5j$Uu6F$Us68$VC5W$UZ6;$Ut5@$Uj5X$Ub6c$Vb5r$V56E$V>6[$V*5s$VL5@$VT5t$
Razal'blade|F<%23$
Razorbeak Gryphon|(OI.t$
Razorbeak Skylord|(OX-t$OG,p$
Razormaw Matriarch|,F^.}$
Razortalon|JOt/j$
Rebel Watchman|F.q7c$
Red Dragonspawn|.E0-p$E7-x$
Red Mechanostrider|P?Q6S$
Red Scalebane|.Du-6%D}-/%E/-`$E/-K$E(-C$E9-U$
Red Skeletal Horse|AUI97$
Red Whelp|-E-/g%Eg00%EM04$Eq05$EA04$Dg/L$Ds/n$Dq/^$Dy/e$E</v$Da/C$
Red Wyrmkin|.E>.'$E(-S$EK-v$
Redridge Alpha|F5h22)5x2j$
Redridge Basher|F5J2+*5X2F)5Y1d(5c2_'5p2g'5V2-%5d1u%5L1p%6'2N$5J2V$5v2H$
Redridge Brute|F5C1H(582C&532R&5,2K$5-2%$5>2X$5%2T$581B$
Redridge Drudger|F5t2o'6'2b%5{2O%5l2W$5n2L$5c2P$5S2Y$5`2a$6.2X$
Redridge Mongrel|F381w(402u'3y2v%4,2l%3e1.%3:1d$3`1D$3@1{$
Redridge Mystic|F5P2+&5f24&5Z1g&5K2C&511V%5223%5V2J$5i2&$5c1v$5L1q$5?2W$5/2C$572P$5;1:$581F$5x2l$5G1I$5g1i$
Redridge Poacher|F3@1r)3f15'391b&361}%352($3G2+$
Redridge Thrasher|F3}2o(4/2v&3t2y%3A2-%
Redstone Basilisk|(.j/($/+.z$/9.{$/2/S$/B.t$
Redstone Crystalhide|(.X/+%-i0B$.b.z$-R0L$.G/5$.5.}$.6/1$.@/+$-a.a$-s0=$
Reef Frenzy|(Ol=v&Pq={&M[=X%P5=y$QF=y$Q0=f$Qt>&$Mg=L$Oz>&$Ql>.$M4=a$
Refuge Pointe Defender|FKQ1)(KE1:'KB0w%Kb1*%KW0v%KC1*$KO1D$Kc18$K;11$K51I$KC1H$K.1;$
Refurbished Steam Tank|P6};K$
Regina Halloran|FDX67$
Reginald Grimsford|FSU8`$
Rekk'tilac|,<L3X$:Z5L$:c4&$:Y3L$<Q52$
Ressan the Needler|,T1;H$
Restless Shade|A/71}&/=2/$/=29$/Z2c$/62A$/I3$$/32*$/d2}$/<2d$
Retherokk the Berserker|JNQ.>$
Revantusk Drummer|FMJ+0&
Revantusk Watcher|FMC+<+M>+*(M7+G&MU+H%MH+L%MT+5$M5*t$M7+9$
Ribchaser|J4/2z&4#2q&381x&3<1o$3{2{$4/2[$391d$352/$3C1x$
Richard Van Brunt|FSx9F$
Ricter|FNn8w$
Ridge Huntress|(;S.s&;F/T&<&06&;x/z%;z/k%;u00%;o/$%;</S$;U.f$;y/,$</.X$<10;$:n-x$;_/s$:i/@$:a/+$:r/:$;%/B$;t/M$<,/1$</.6$;T/R$;M/K$;D.-$<0.G$;*-l$<(/:$;;-x$:p/V$;0/L$:i.F$<J.Y$
Ridge Stalker|(<D/z&<s.%&=V.S%<I.&%<S-i%<K/A%<Q/U$<8.-$<z.C$<:/p$=,.7$<Z/8$<:0&$<--{$<R//$<F/5$<-/c$
Ridge Stalker Patriarch|(:w1$%;[1B%;21-%;H0z%;i1:$:j0T$;y17$:U0X$:w0W$;20F$;V1l$;b1O$;(0t$;q1@$;R1`$;<0U$;L0j$;#1[$
Riding Raptor|(M@+=$
Riding White Stallion|(W56Q%5_7n$D[62$4/8J$
Rifleman Middlecamp|F=y7f$
Rifleman Wheeler|F=z7f$
Rift Spawn|7S'9?)52:a(
Rikqiz|F&-9K$
Riley Walker|FSy9C$
Rippa|,%'9?$%{:X$
Risen Drudge|AV4(F7V'(U4Us(H*U{(=%
River Crocolisk|(.?80%-Z72%.'8B$.78e$-w7W$-m7=$-T7E$.&7w$.@8B$-v7E$./8J$
Riverpaw Bandit|F/a;;+/a:Q)/H;:(/G:}(/`:p(01;Z'08<+&0?;v%/[:^$05;M$
Riverpaw Brute|F/i=_*09<'(05;Z'/S=h&/d=l%/o=l%/_;3$1*=}$/M:H$
Riverpaw Gnoll|F3J;7+3G<G(3C;b'3#<e'38<E%2q<m$
Riverpaw Herbalist|F/O=b'0t=s'0u=f%/l=Y%/}={%/a=j%0O=p%1)=l%0;=?$0i=p$
Riverpaw Miner|F19=p&1#=w&1;=z$1,>#$
Riverpaw Mongrel|F1(=s+0#=z*2T=M)0N=r)27=9(0q=n'/S=g&09=@%2E=Y$27<}$2)=0$2I=*$
Riverpaw Mystic|F/H:o&/8:i&/6:X&/B:G$/M:T$/9:@$
Riverpaw Outrunner|F5u5r*5j6-)2>:9(2`9t(2V:/'5O5y'2k9}&2G:,&5q5}%2c:3%3+9x%2i:)$5X6+$25:($2C9p$5y5M$3.:)$5:5x$2:9w$5/5x$2s:*$5o5+$5b5}$4r5t$379z$5[5s$
Riverpaw Overseer|F/2:m$/4:U$
Riverpaw Runt|F5u5t'2g9v'5L5w'5o6.'2J:+%2Y:3%3&9[$2?:;$2j:($5t5a$329T$2Y9Z$
Riverpaw Scout|F2z<c'3I<G'3L;;%2H=P%2K=*%27=8%3@;b%3@<:$26=#$3A<Y$24<s$37<P$
Riverpaw Shaman|F2y<f$
Riverpaw Taskmaster|F/7:e-/7:T(/H:n(/?:F(/P:U'/G;;&/^:n%/P:f%/K:z%/3:n$/C:Q$/a;:$/g:u$/@:9$/a:S$/g:J$/o:_$
Rizz Loosebolt|FQI6i$
Ro'Bark|JLR5D$
Rob Bridenbecker|F4W9-$
Robert Gossom|FSw9E$
Robert Richardson|F7.<+$
Rock Elemental|7:?/?(<d1C':Z/R':g/n':L/8&:F/L%:Y/E$:0/D$<W1H$<X17$<b1T$:^/0$:e/S$:o/a$
Rockhide Boar|(3B6_(3U6o(3;8&'356a&3O7M&3N6L&3N7w&3I66&396A&3$5_%3c6u%335D%3+7K%3N7)%347;%3:8>%3;7e%308)$3O7j$3Z7&$2y7,$2n79$3/64$3J5L$318@$3B7Q$2z8<$376)$3'5N$317t$2b82$3c5k$3(6)$3R7<$3R5W$2w7M$2W88$3Z74$376L$2q7E$3+5@$3P5m$3[5b$2s8*$385O$3C8F$2{7>$3+8I$3J6o$326y$3(7&$3J74$2f8;$377F$3Y7I$3H6&$3&80$3B7@$3?5F$
Rockjaw Ambusher|F?%3N&>h2{&>p3>%>W2n%?73-%?/3V$?#3;$?+3/$>s31$>J2Y$>V2Z$
Rockjaw Backbreaker|F>v2>'>[2?$>b21$
Rockjaw Bonesnapper|F?,3S,?<3B+?/3B'>s3P'>j2z&>w2<&>L2N&?137$>92o$>X2;$>z36$>f3R$>F2i$>R2F$>A2^$
Rockjaw Raider|F=V8N'=n8I%=T8`%=`8J$=G8W$
Rockjaw Skullthumper|F>Y3Z,?33;*>I3z*?:3I'?)3U'>K3k&>o3N&?&37%>P3U%>T4%$?33G$>}3M$>X3n$
Rockjaw Trogg|F=&90+<x8{+<l95(=%8n&<n9E&<x9>%=6:D%=.9*$<j9#$<u:8$=4:Y$=0:5$=2:+$=*:c$=F:%$<c:3$<l:($
Roger|F4M2,$
Roggo Harlbarrow|FGP1A$
Rogue Black Drake|-7c6u%7s6i$7j6`$
Rohh the Silent|J4D.g'5*/1%48.`$4V.^$5#.}$5K/2$56/<$56.}$4e/0$
Role Dreuger|F1'50$
Roloch|J+V7r&,#7q$+u7z$+d7v$
Roman|F6^:,$
Rot Hide Bruiser|EQw:E$
Rot Hide Brute|AQc:.)QB:;(QU:;&Pv9x&Qp:F&Q,:2%Q*:&%Qp:-%QC:0$Q:9z$P}9m$
Rot Hide Gladerunner|AQv<h(R5<c&Qt<X$R3<q$R&<U$
Rot Hide Gnoll|AVX9B%V>9E%V09>%Vr9X%W'9W$W%96$VL9G$W'9D$VU9R$Vg9N$V29G$Vx9=$V_9Y$
Rot Hide Graverobber|AVA9n*V'9['V49c&VJ9e%VP9Z%V;9y$V39o$V:9J$VV9j$VB9P$V3:%$VE:*$
Rot Hide Mongrel|AW49M'W/9=&V{9L%W,9-%V[93%W<9E$W(9b$Vp97$Vh9=$Vf9,$Vo9F$
Rot Hide Mystic|AR%<o&Qw<c&R6<m$R8<`$
Rot Hide Plague Weaver|AQg:&)Q`:?&Q,9v%Q%:6%Qu:G%P}9z$Pr:)$Qu:-$QS:5$Q;:'$Pm9j$
Rot Hide Savage|AQp::2Qi:3$Qi:A$
Rothos|.Qe,W$
Rotted One|A1W9$&1b8f%1N8i%
Rotting Ancestor|AW`:5-W8:;'W=:+%WR:A%WK:L%W+:?$W5:a$
Rotting Behemoth|7Uc1x(Us1b&UU1x%Uw1t%US1q$UG1C$UY1Y$
Rotting Cadaver|ATN3a+T13z(TJ3m'T:4'%T83h%TO3u$T@3q$TE4%$
Rotting Dead|AU/:&(UZ9t(U?:-&U'9u%Ty::%U`:-%Uv:9%Uw:'%U':1$Um9o$U@:Q$Tn9x$U<9v$Uq9e$Tp:0$UQ:A$U/:R$U@:A$Ty:'$Uz9b$UZ:8$
Rotting Ghoul|AS82t)SC3&'S630%S*2w%S)3'$
Rotting Sludge|UTh,/$U9)s$UA){$U&,*$Th+r$UR)`$U7)c$
Rousch|FK+51$
Ruklar the Trapper|F4g6=$
Rumbler|;:+1C$:P2:$:91H$:K2)$
Rumbling Exile|7Je2-(JT2:&Jk2;%JU2#%J^24$Jq23$JP2,$Jl1}$
Ruppo Zipcoil|FPJ0*$
Rusty Harvest Golem|P2`;L)2z;4(3,;+&2[;U$37;+$
Sahvan Bloodshadow|AUP9<$
Saltscale Forager|F,9:8%
Saltscale Hunter|F,::D&,E:&$,H:7$
Saltscale Oracle|F,H:/',<:2$
Saltscale Tide Lord|F,B:+%
Saltscale Warrior|F,@:1%,O:+$,D9d$,W9e$
Saltwater Crocolisk|(-A:`%-2:O$,k9^$-*:Z$-#9r$,{:S$+L8J$-o;E$-1:c$,P95$.+;t$,m9M$
Saltwater Snapjaw|(N.+:&O5*u%N)+Z%OA*t%O>*i%No+0%P1*g%ON*j%P+*q%Oo*k$Lt+D$Ns*Z$M*+O$Mg+%$N}*b$NQ+D$Nb+D$N#+S$N.+D$N}*Q$N6+J$Nb+3$N6+`$Nb+$$Ns*k$N{++$PI*m$NJ+P$NX+=$O2*c$Ow*f$Ot*S$PB*t$O^*m$Ni+<$Ow*w$O4*Q$MU+%$Mo++$My+($OR*w$NN*[$NG+-$N?+C$Nk*v$Nb*I$NJ+8$P0*O$N0+$$P=*b$NM*I$Na*X$Oe*g$
Samantha Shackleton|FSg8k$
Sammy|AR41'$
Samuel Fipps|AT`<6$
Sand Crawler|(3R<q*3X;r(3^<8'3^<-$
Sand Shark|)X39m$X7;:$X3=2$
Sarltooth|(Dt3=$
Savage Owlbeast|FOm..$Oz-+$Ol-2$P0-,$P7,}$O[-x$Oo-b$OI-d$O<-6$N},_$OU.'$
Sawfin Frenzy|(1H-_$1[-;$1J-1$1:-3$16-^$1,-K$1*-6$1c-R$
Sawtooth Crocolisk|(2B-t%1;.O%1r.S%18.A%1^.P$2#.o$25.>$1Y.>$1c.7$1n.t$1I.>$1u.F$2..J$2$.<$2>.'$3&-=$3'-K$1S.G$2t-J$23.-$2o->$
Sawtooth Snapper|(3,,x%/A,p%2U,Y$2%,>$2o,d$3a-$$3)-,$2b,u$2S,m$2D,k$/C-:$/T,R$3E,k$2.,T$2q-)$/B-+$/O,f$32,X$/M-%$2:,P$1:,A$2C,X$0s,Q$/D,Y$0y,I$2o,u$2<,b$2`,c$26,B$3J,}$3&,O$2L,u$2n,D$
Scald|;;e40$;B5-$
Scalding Broodling|-9Q1N%7s28$9Y32$7W4F$7}4`$7Y1^$7N2u$8B40$9@2L$9;2Z$7b24$7P2U$8O4@$9>2h$9R1%$
Scalding Drake|-7@3'$7g1s$7Q4F$
Scalding Whelp|-<w,F(<d,R&<n,^&;1--%;?,x$<<,T$;i-M$<L,X$<a,t$<h-$$;Z,h$;q-D$;X-<$<I,K$<S,c$;A-7$;:-=$;n-9$<Z,k$
Scale Belly|,)a6s$)K7'$)j6f$)U6a$
Scalebane Captain|-1t,a%2$-5$1h-x$1w.-$0q,z$1`-#$0f,u$0k-)$1f,;$1K,b$1J,Q$1v-*$
Scalebane Lieutenant|.Do-$&D#,k$D-,t$Ct,c$Cv,t$
Scalebane Royal Guard|.Cg,x'CP-E&CA-L&CK-(%CQ-6$Cf-($CP-U$CC-:$CZ-2$
Scargil|JKd8b$
Scarlet Archmage|GSO(N&Sh(I%Sf(Z%Sr(R$SJ(Z$SZ(f$SO(d$
Scarlet Augur|FW363%
Scarlet Avenger|FV^2o%Un2j$UY3#$UM3($U<39$
Scarlet Bodyguard|FWj6e%
Scarlet Cavalier|GWD4C)
Scarlet Cleric|GSY)7.T*(s,T))K&Sy(w%S^)+%Sy(h%Sc*Z%Sg)S%T@)P%SV)?$Sd)>$T4(n$T-(f$Sr(o$St)X$T6)`$So)C$SW(x$
Scarlet Convert|FT4<1)T(<%(TB<+&T)<:%T7;z%T?<7$Sx<*$Sr<3$TS<4$Sl<+$
Scarlet Curate|GSP(J(Si(U'SL(e&Su(K$Sz(X$
Scarlet Disciple|FW363%W:6$$
Scarlet Enchanter|GT$(q3Sh)%'Sb)8&ST)7&T@(g&T0(u%SX(}%Sb*[%T+)$$SN(u$Sn)W$Sy)W$Su)K$SN)J$Sl(u$S_),$S})+$
Scarlet Executioner|HW)3u$
Scarlet Friar|FU06k)V95g(U(6Q%Wc6e%U&71$Wn6f$U87%$V+5l$U66U$W:6j$UE6K$Vp6k$
Scarlet High Clerist|HVd2h$
Scarlet Hunter|FU#31(T@4O&S*41$TG3c$T'4i$
Scarlet Initiate|FS{<3&T1<,&T*<8$TC;y$Sv;}$T+;{$
Scarlet Inquisitor|GSU)7%
Scarlet Interrogator|HWB3{$
Scarlet Invoker|FTD4R&U%3/%TH3c$S*41$T&4i$
Scarlet Judge|JW+4@$
Scarlet Knight|FU93A)UW2}&U[2J$Uk3R$Ut3I$V#3c$Uk3t$Uk3f$
Scarlet Lumberjack|FUm4',Uy3X)Us3s%Uv3l%Ug3y$Uc3n$Ua3U$V+3a$V'3K$Ul3K$
Scarlet Mage|FUT3$&U?38%Ua2L%
Scarlet Magician|FWF6L(WJ68&Vu63%Vs6C%W%6*$Vp6'$W)6<$W>60$
Scarlet Magus|FWA3}(WN3i'
Scarlet Medic|FTD4Q'Ty30&T'4h$TH3d$S*41$
Scarlet Missionary|FT::f&T/:L&T/:-%T7:=$TD;6$Sz:D$TC;D$TK:w$
Scarlet Neophyte|FWN6j$Wg6i$Wn6b$W16p$WY6i$
Scarlet Paladin|FW*4;+WM46+WM3i*W<4:(W,3w'W;4$%W'3q$Vu45$WB4G$
Scarlet Praetorian|GSP(J,SW(^)Sp(S'SS(o&Sf(f%Sd(p%S{(P$SZ(C$Sq(^$SF(g$
Scarlet Preserver|FW'6M$W&6C$WB60$W66E$
Scarlet Priest|FVy45&WH3i$
Scarlet Scout|FVh6:&Vy6,%Vj6*$W16K$Vy5w$Vs5i$W=6<$W'63$WM63$
Scarlet Sentinel|FWE4B-Vo3W(W:46%Vy3g%WA3b%Vm3c$V{42$W:4#$
Scarlet Sentry|FW36+'W:61$
Scarlet Smith|JWS41$
Scarlet Spellbinder|FVc2i*Uc2p$Ul2e$
Scarlet Vanguard|FW06t&Vw6x%Wc6c$WF6e$Wo6g$Vp6n$
Scarlet Warder|GSW)60St)S+Sx)$)S[*_'S^)%&Si*V&SM(y&Sw)1%Sr)=%T1)P%Se)1%T&)Q$Sg)O$Se)%$SY(w$Sf)Z$T((o$SY)U$SI)D$T:(t$Sr(n$T4(f$
Scarlet Warrior|FUz<p-Ul<W'UV<g&Ub=)&Un<0%V+<k$Ux<b$U}<{$Uc<O$UZ<t$Uq<}$Ud<l$V(<Y$US=$$Uk<u$Ur<<$Ul<d$UR<S$
Scarlet Worker|FWj3w4WS4%2W83r0W44.)WZ3r(
Scarlet Zealot|FV;5d,T4:9'U*6X&U/7&&T%:5&T/:E%U77-%T9:%%V95x%U66M%VE5h$VB5r$T?:C$U/6q$T$9x$T;:_$TF:J$U66c$
Scarred Crag Boar|(@h21%?=1S$>I36$?*3*$@c1p$@w1k$>Z2o$?K2x$>m2?$>^2;$@L1j$>{3L$?b2:$?W1B$>=3P$>A2x$?D2n$?v2+$?w27$?Q1V$?F2E$?@1=$?W26$>r30$>N2G$?=30$?)2'$@O1s$?K3($>p2$$?32<$
Scarshield Grunt|F9T4Y)9W4i$
Scarshield Quartermaster|J9P4^$
Scarshield Sentry|F9W4b(9O4Z&9O4j%9=4n%
Scorched Guardian|.;l,h%;`,H$;`,W$<',Y$;q,X$<1,`$<',i$;V,P$;i,w$;x,e$;j,Q$
Scorpok Stinger|(/w0&&/l04%/V/E%/20W$/J0K$/H/M$/T0W$/m/A$/:0O$/g0Q$/*/j$0,0A$/-/x$/Z0'$
Scourge Champion|AVZ)9%UY.*%V,)a$U$.B$V9-^$V<)a$UB.G$Vn(j$W')#$VW(Q$V$)g$Vo)-$
Scourge Guard|AVp*V&W%*Z&Vu*M$Vy*n$Vn*m$W8*v$W6*c$Vp*}$W/*p$W.*z$
Scourge Siege Engineer|AX6+D1X?+M%X-+J%X6+Q$
Scourge Soldier|AWM01%WY/6%WU0;$W$-I$W>.>$XB/T$W?-z$W>0,$W6-J$W=.s$Wb0.$X#-+$Wp-3$W8.I$W/-C$W'-q$W601$W8.6$W=/($WP/m$WL0M$
Scourge Structure|UX7/P$XE-y$X).r$WV.T$W#-Z$X*.M$Wu-?$W0/.$
Scourge Warder|AWz.h$X,/4$X2.E$WR.'$TN+E$Ta+D$X#-x$
Scuttling Mechano-Tank|P?Q6G$
Sea Crawler|(2o=a*2e=h%38=;%3,=F$
Searing Ghoul|ARr4F'S$3v'Re43'S#4>%SS3p%S>3N%S44O%Rr4%%SA3a%RV4I%R`3l%Ri4P$S13?$SL43$RP3n$Rq3b$Rh3v$SS4$$S(3P$S04h$S&4R$S;4A$S)3c$
Searing Lava Spider|(:Z4<&:i3m%:33h%<93o%<U3g%:^3j%;(4E$:93X$:h4/$<)4#$:Z4*$<+3s$<f3f$:f3{$<Y3X$;,40$:w3n$<:43$:w4;$
Searscale Drake|-7)5^$7j6#$7[4f$
Seeker Aqualon|;4C0/$3e/c$470($
Selina Pickman|FSU8`$
Serban Oprescu|F7-<($
Sergeant Brashclaw|J26=5$
Sergeant Houser|FSm9N$
Sergeant Major Skyshadow|F6+9Q$
Sergeant Malthus|F.Z6'$
Servant of Allistarj|F.o.^$.H.g$.'._$
Servant of Azora|F3s6<-
Servant of Grol|F0,0p$0A0^$.=03$
Servant of Ilgalar|24a.x.
Servant of Razelikh|F-J.j%-</c$-w/S$-a/[$-E/p$-i.t$
Servant of Sevine|F.q1/$.L0r$.I0_$
Servant of the Hand|G-K<-%
Servo|P<40T$
Sewer Beast|,5q;'$5e:?$6L:x$6x:?$6d9b$6*9b$
Shade of Arugal|AMd<U$
Shadow Panther|(37-G&2A,;$0g-e$2.,6$1V,*$2K,>$2T-I$2X-1$1/,R$1h+w$
Shadowforge Chanter|F<{/L+=&/V&<p/I$<z/A$<n/=$
Shadowforge Commander|J=#/S&=&/J$
Shadowforge Darkweaver|F<c.`(<o.Y$
Shadowforge Digger|F=X/a.=G/Z)=q/5)=j/''=[/Q'=_/i%=W/n%
Shadowforge Ruffian|F=[/t(=F/['=g/Z&=k/F%=U/O$
Shadowforge Surveyor|F=n/2+=N/W(=a/Z'=T/u&=l/;%=b/+%=d/7$=i/W$=p/&$
Shadowforge Tunneler|F<i.Z-<l.e$
Shadowforge Warrior|F<s/A+<x/O'<k/8&=*/R&<d/J&<d/2$=&/H$
Shadowhide Assassin|F4_.t$4J.{$
Shadowhide Brute|F5#.y'50.u&57.t$5//.$4p.n$4G/>$4i/6$4l/+$
Shadowhide Darkweaver|F4b.x+4I.q*4p.u$54/<$4b.U$59/0$4P.Y$5H/2$4=.c$5*.u$
Shadowhide Gnoll|F4f/1(4F/?&4S/4%49/F%4^/:$4k/X$4T/E$4I/)$4q/8$4q/G$5#/;$
Shadowhide Slayer|F4`.q(4=.`(4J/'&54/:%4F.l%50.t$5I/1$
Shadowhide Warrior|F5//0)4j.x&5H/3&4d.m%4{/-%5&.}%54.p%58/($4m/'$5$.k$4:.T$4E.h$4I.^$
Shadowmage|FVx(x&V/-X%VK(`$V0-N$V(-i$VX(`$
Shadowmaw Panther|(,k5k$,k5X$*f7}$,(63$)l7N$,Z5j$,?5P$,/6:$+-7`$*e7P$+y6<$,F5Y$)z7J$,V64$,H5g$+<7M$,q5t$*M7Q$,75X$,P6($+@7X$+q63$*17J$)o7p$
Shadowsilk Poacher|F<[3Y(
Shadowsworn Adept|F.%._(.E.n'/&.J&/'.6&/1.D%.r.Q$.j.a$/#.d$
Shadowsworn Cultist|F.s.Z)/(.J(/*.?%.G.f%.&.e%.N.q$.4.h$.A.t$.n.N$
Shadowsworn Dreadweaver|F/#1)'.O0W$.@0a$
Shadowsworn Enforcer|F/%1('.D0Y&/)0u$.T0o$
Shadowsworn Thug|F/*.K'.t.W&/'.?%.Q.f%/*.`%.6.c$.@.c$.H.m$.(._$.-.i$-x.k$/'.4$
Shadowsworn Warlock|F/$1)&.N0d%.B0e%.v0x%
Shailiea|F61;)$
Shambling Horror|AV480%V+8C%
Shanda the Spinner|,?S,Q$
Shara Blazen|FNs5S$
Sharpbeak|(N>-}$
Sharptooth Frenzy|(-;73&,`7>%+=8.%+Y7S$+e7M$,57F$,s7%$+H7n$.>8^$-*75$-U7:$-q7N$-*6x$.)7k$
Shellene|F6W:E$
Sheri Zipstitch|F1,4r$
Shleipnarr|6;?3a$
Shooting Mechano-Tank|P?V6D$
Shore Crawler|(/x>?*/(=y(0*>A&.u=q%.N=;%/2>$$.n=n$.p=b$
Shorty|F=z7e$
Sickly Refugee|FLw<V,M)<j&M3<f$
Siege Golem|9;O2$$<(/r$<I/U$;J1($;E1k$;a0_$;71<$<A/o$;[1#$;P1;$;P1V$;x02$;x0`$<)0A$
Silas Zimmer|FT%8M$
Silt Crawler|(3P-$&3),P&3?,c&0,,J%33,N$3M,p$2l,:$0%,U$3L-4$/Z,g$/y,B$30,X$2u,3$3B,q$2u,@$06,/$0=,9$2`,-$
Silverback Patriarch|('`85&(#7g%'h8$$'k7i$'j7s$'W8&$
Silvermane Howler|(Nd.V$Nq.d$Ng/f$O#.E$NQ/F$On/=$Nu.>$P8.9$OP/M$NZ/1$Nt.X$On/3$Nb/%$O</.$O3/B$N>/?$NY/Q$Op/R$Nn.1$Od.d$
Silvermane Stalker|(O?,@&O&,1&OZ,q&ON,M%N{+n%O6-;%O-+h%Nr+{%P'-t%O_,N%O--{%O5,6$Nd,&$OU,9$P*,x$Oc-/$O>+M$P$-e$O?,a$NX+y$Om-($On-_$O++v$O8.5$OG+o$OE,w$O6-K$OR-#$Ne.<$O5,%$O3,n$Nl,?$OF+=$OO->$N},Q$O/-/$OH-J$O^+K$OZ..$Nj,S$O*,z$Of-F$Ov,9$O:-4$OZ-@$O_+`$O3+V$
Silvermane Wolf|(OE/g'O_/u&Oy/t%NU0<%OB/y%Ne0'%NW0a$N/0j$Ni0C$O20v$O4/d$OV/g$Nz0t$O<00$O20?$OM1/$Oo0,$Nd0j$NN0J$O>0k$O90X$Nv0)$O}0$$
Simone Cantrell|FO)3q$
Sin'Dall|(-58i$
Singe|.4C/S$
Singer|JLS2S$
Skeletal Acolyte|ASB44&S&4Y&S34A&R}4B&SQ3c&RO4I%Rn4[%RO4/%S94&%Ru3r%S<3M%SI3N%SX3v%Re3e%S13Z$Rj4<$Ra4&$S43i$S/4*$Rw4($SA4E$SA3k$SN4;$S(3J$RT3j$Rg3o$RZ3t$R[4E$S;3X$
Skeletal Executioner|ARz4'(Ry3X'Ry3p&S/3x%S?4*%Rr3R$Rd4a$Rs4h$Rk3Z$Rb3t$RO4<$S&4h$S+4[$RN3u$SH46$S13H$Rz4L$Rm3k$R_4H$SS4D$SQ4.$S)3@$SO3t$S&4E$SK3Y$Rl4($Rt4;$S94V$
Skeletal Flayer|AR'2q*T04l)T*5%(So4x(S}4k(R?3J&R#3a&RI3>%Qy3N%T-4v$Sy5/$Sn5+$R43Y$R&3<$Qp3Y$Qf3c$
Skeletal Healer|A1K9D'1A9N%1U9Z%1[9D$1a9R$1x9E$2)90$1j9H$
Skeletal Horror|A1#9%*188s*1$9E)0E4N(1&9S&1:9P&0;4P%0R4H%189'$0N4X$1C8w$
Skeletal Mage|A/b4Y&/h4G&/o4U%/x4e%/T4a$0(4T$
Skeletal Raider|A1L9M)1c9A(1n9D$1V9U$1G9<$1R9@$1e9Z$
Skeletal Sorcerer|AR*2o.T34r(Sy4{'T+4f&T$5/%R$2u$T25%$Sg4t$Sv4j$
Skeletal Terror|ATN3c,TH3w'TI3Y$TU3q$
Skeletal Warder|A1T9C(1v9E'1a9Y'1c9J%1J9K$1X9;$
Skeletal Warlord|ARz3{%S94<$SL4/$Rg4S$Rh3j$
Skeletal Warrior|A/h4e(/f4P'/u4L&/q4Y$0#4b$0%4N$
Skhowl|JPU8&$
Skullsplitter Axe Thrower|F*O6'&*K5j$*d6=$+a63$*96+$+P63$*^6($*R6g$*j5i$+(6q$+F6<$*v7$$+36*$*Y64$*I6<$
Skullsplitter Beastmaster|F*?6S%*>6%$*06V$
Skullsplitter Berserker|F)z5{()r60%*-5x$)s6W$)x6j$
Skullsplitter Headhunter|F*,5y')k6d$)u6:$
Skullsplitter Hunter|F*-6<'*:6M$){6K$*Q6K$*[6B$*W6%$
Skullsplitter Mystic|F+I6;'*Q6[%+66J%+(6v%*:5p$*y7%$*P6,$*Q5s$+06_$*Y62$*Y5}$+%6^$
Skullsplitter Scout|F*16;'*96P&*A5q$*%6R$
Skullsplitter Spiritchaser|F*+5x'*55{$)s6V$
Skullsplitter Warrior|F*z6w(*^6('*M6[&*`5m%*?5n%*J6K$+F6H$+<6#$*V64$+?6e$+J65$*H62$*c6K$+86I$+<6v$*u6h$+D6+$*m6[$+,6f$*B5{$
Skullsplitter Witch Doctor|F*46A&*86V%*96L$
Sky Shadow|(0`3#$063#$1T38$0W2Q$1m2W$1'3&$0r2q$1/3A$1(3G$0&2h$0j2E$1'39$0P3,$
Skymane Gorilla|(%F7:%%t7)%$s7T%%d7;%%/7%$%&7.$%27=$%z7<$%O7%$%@7%$%U75$$p7?$%k7O$%c7%$%V7?$
Slark|J2Y=f$
Slaughterhouse Protector|AWW.S$XD-{$
Slave Master Blackheart|J<24c%<Z4K$<e4c$;q4h$
Slavering Ember Worg|(8'2>$7a1r$7f2I$8K1Q$7P2b$
Slavering Ghoul|AR@3F+R&2r*T.4k*R'3C(R*3S'T24{&RE39&Sz4x&RN3B$T#5+$Qp3I$Sj4t$Sw4f$
Sleeby|FLh/9$
Sludginn|YC^5d$
Small Crag Boar|(=>:@+=/:V*=S:B*=W9h'=I:L&<_:(&=M::%=U:R%=?:Z%=X:/%=59N%=Y:#%=E:Y$=#:Q$=@8u$=G9{$<f:H$<s:)$=L9r$=::)$=T9($=$:c$=D9h$=A9W$<s:_$
Smoldar|;;)5Q$
Snapjaw|(PZ9.'Qs7k'Q>81'PP96&Px8Y&R67[&PE9N&P341&QL8(%QY8'%Qe7y%Q28;%Pa8y%O`4g%Rr83%Ov4H%Pn8o%PM3x%PN9F$R(7a$Pq8d$Q(8R$PV3j$Oo4U$Pc3Y$RW8$$Pq3>$MJ5y$Pl3I$N&53$NH50$P@4+$NY5-$Mp5@$O#50$Pm8y$RV7a$R_7r$Oj4a$O{4;$PG9b$Lt69$M>62$Nj51$Q08J$MV5e$M,66$Mh5Q$Q&8G$QK82$Ld69$O05.$N753$OA5($
Snapjaw Crocolisk|(,g7-%,R7A$+p7V$,c7H$,f6z$-=6v$-47G$,Z77$-47'$-E7$$-275$+c7Y$-K7.$,$7@$+r7A$,<7L$+f7A$,y7=$,@77$-#7.$+P7^$+n7L$+X7D$+K7Q$-D7F$+C7g$
Snarlflare|15@13&3t1e%4$1X%5:0t%5K1/$5@1C$5>0j$
Snarlmane|EQi:A$
Snickerfang Hyena|(.P/s%.r0O$.?/T$.X/d$.c/v$-E/k$.b0,$.j0E$
Snow Leopard|(@b8P&?#9G&@[2C&>e4f%?.5T%?X9a%>A5,%@A9(%>E6N%>.6h%>U5&%>O6[$@s8)$?^9n$>t5Q$>O4_$@<96$>m5A$?n9N$?O8q$?E9B$>Q5c$@P8<$@W82$@e8_$>86^$?<9=$@`23$@@9?$?K9N$>S51$>F4R$>a5i$?V8Y$>Y5Q$>`4Y$>g5s$>i5J$>l5,$>u9U$@=9M$A'8=$A47;$>96N$>K4q$@(9U$>H4{$@P1v$A/82$>g6`$A/7J$A07m$@N8j$>[5t$@J8($>E5Y$>K58$
Snow Tracker Wolf|(?c7%)?b7D%?i69%?Y74%?q6L$?k76$
Soaring Razorbeak|(Om21$Ol2B$
Solomon|F4(4b$
Somnus|.0g-1$
Son of Arugal|GMJ<f$Q)<K$RT=T$
Soolie Berryfizz|FA84k$
Sorrow Spinner|(2D/V&2E/D%1U0;%1$00$2)0Q$28.r$1E0o$2J/2$1m04$1c0;$2J/n$2*/L$1p0X$1/0R$1G0c$1E0*$0v0D$1#0P$1.0A$2F-A$1P/w$1>/g$1$0<$
Soulless Ghoul|AR^4>&S%4'&RT4&&S83p%Rc4S%SQ3U%Rx4d%S04Y%SI3p%RV43$Rk4D$Rt3{$R{3I$SI4($S+4M$S(4p$Rr4T$S(3Z$RV4U$S:3R$S)4<$S83B$SA3}$Rp4q$Rr3Z$S648$SZ45$
Southern Sand Crawler|($e94%$a88%$x93%$x9X%%H8}%$e9F%$v8L$%@8i$$j8r$$v9x$%C9>$$v8w$%-9f$$_8y$$k9i$&(8N$%/9p$%#9%$
Southshore Crier|FLv6n$
Southshore Guard|FM)7+(LX6p'Lj6p'Lh6[&M+6X%L{6q%Lf7%$M*6h$N{7F$M56n$LQ7$$O*7>$LP6_$LF6n$L[6O$
Spectral Attendant|ARy3v&
Spectral Betrayer|AV2,M-
Spectral Corpse|AU#,.)
Spectral Defender|AV1,L&
Spectral Marauder|AT},.'
Spiteflayer|,.G/#&/$.q&.?/8%.s/>$.Z/($.h/+$.e/6$.7.y$.d.z$.).t$
Splinter Fist Enslaver|F/;7}$/=7g$/-7i$
Splinter Fist Fire Weaver|F/j7y&/Y7Y&/V7t$
Splinter Fist Firemonger|F/c8)%/27m%/B7i$/M7r$
Splinter Fist Ogre|F/h7f&/j7V%/U7a%
Splinter Fist Taskmaster|F/W7^$/x8+$/e7q$/n8*$
Splinter Fist Warrior|F/p82'/F7q&/U8*&/D7z$
Spotter Klemmy|F=z7f$
Squiddic|J3j0n(4J1K'4F0n&4V17&3t1$&3x0g%4W1&%4B0`$4Q0w$4B1[$4#1?$3s1?$4-1>$4)1-$491Q$4/1G$
Squire Edwards|FUl(:$
Sri'skulk|,UR5X$
Stalvan Mistmantle|A1V4f$
Starving Buzzard|(=1.9$<s.0$<y.A$<I.,$=^.P$=$.x$
Starving Dire Wolf|(2J7b&2A7v&208=%2X65%2+8S%299D%2;84$227x$2'89$2E7>$2#8s$1v9o$2T5i$2E7P$2U7,$1}9c$2X4($1y8}$2,8x$0$9d$1{8J$2K4h$2,8e$2M4P$2594$0}9p$238+$2M7H$2N77$2(8,$
Starving Mountain Lion|(M{6O'Mi6K&Mq7i%N;6k%MQ6H%N96D%N76S%MD7k%NW6=%NG6D$M^6^$N%6c$ML6Z$Me7M$NW7$$MZ6;$MM7s$N(7f$N%7I$Md7e$Md5{$N*6v$M^6*$M`6k$M-69$M56R$MM6<$M57<$M{7t$ME7<$
Starving Snickerfang|(/N04%/_0K$/s03$/t/J$/u0H$/8/x$/a0A$/h08$/F0X$
Starving Winter Wolf|(@.8^%
Steam Tank Engineer|F7);L*7C;U)
Steamwheedle Bruiser|G+d8s&Tr8}&Tu9/%Ts9A%
Stephen Bhartec|AT[<9$
Steven|F5v:5$
Stitched Golem|AVy(Y%Tz.F$U/.4$V$-x$UQ.6$Vp(S$
Stitched Horror|AWX.V&XG-{&WU/G%W;-@%X@-z$WP.U$TK+V$W>-Q$WW.m$WI-9$W{.>$WS.A$XS/T$WL/<$U1+b$Wi.,$Wt.7$Vx/*$Wq/^$Wc.F$X*-E$Ti+:$To+o$WB/8$WH.8$Wk.O$Wc/e$XD/e$XA-^$W}.-$T`+i$X+.W$X)/%$W7-[$
Stockade Archer|F6):_'
Stockade Guard|F6*:_'
Stonard Cartographer|F1U.h$
Stonard Explorer|F3(-X$1:.)$2Z.D$2E.`$1O,($0L,j$
Stonard Grunt|F12.r%1?/2%1T/*%1?/=%1S.p$1H.l$
Stonard Hunter|F06,`(
Stonard Orc|F1E/3$14.o$1?/,$
Stonard Scout|F1Q0m&10/c$1:/J$
Stonard Shaman|F04,`$
Stonard Wayfinder|F1U.e%
Stone Fury|;Pv5E$
Stone Golem|7=%/Q(
Stone Maw Basilisk|(.>7{$.N80$.R8P$.N8@$/$9%$
Stonesplinter Bonesnapper|F@{.R'=K/q&=Q0'%A..Q%@s.D%=I/d%=C/q$=f/`$
Stonesplinter Digger|F>m-1)>c-'%?2-0%>n-?$>k,y$?$-=$?4-@$>w,z$
Stonesplinter Geomancer|F>{-3'>m-4%?',x$?3-E$>d,{$?1-7$>u,y$
Stonesplinter Scout|F?<0P)>=/x(>D03'?e0Y&>,0*%>(05%>V/r%>T0#%><01$>G0%$?g0L$>M0@$>R06$
Stonesplinter Seer|F=X/w)@f.l(A3.t(=x0J'A&.a'={/s'=d0B&>0/k&=o/j%>'0A%=l0M%=o/y%=d0#$A/.k$=t0<$=d/s$@q.d$
Stonesplinter Shaman|F=J/l)@u.E(=B/x'A&.T&=e/`&=O/y$=V/c$
Stonesplinter Skullthumper|F=r/m+=j0H(=a/r'A4.q&A'._%>'0G%>'/m%@j.s%=k/z$=n04$=W0*$
Stonesplinter Trogg|F>A05+>W0(*?a0U)>20,(>O/u'>O0=&>+03%??0Q%?e0H$?K0P$?o0P$
Stonetusk Boar|(2`8Y'2W8z'3s8^'2m9R&2l8T%2R8l%3Q8W%3#9X%2W9C%339U%2n9D%2s8[$3C8T$3I8m$2I8[$3/9?$2j8J$2U94$3v8?$3_8M$2z9O$3z8o$3.9M$3j8L$2_8g$3e8B$359G$3Q8u$2c93$3I9$$2M9+$3>8p$2m8q$
Stonevault Basher|F<1-p$<4-e$<>-q$
Stonevault Bonesnapper|F;3.j(;'.e&:{/#&:v.o%;;.s$
Stonevault Cave Hunter|F=;/t*=N/g(=Y0(&=G/s$=N/{$
Stonevault Rockchewer|F=N0''=8/z&=L/h&
Stonevault Seer|F<8-j%<C-p%
Stonevault Shaman|F;,.q';+.}$
Stormpike Battleguard|GO57Z*O?7j'O,7O%
Stormpike Mountaineer|FB<3m$
Stormwind Cannoneer|F7G;I&6j;;$6x;:$
Stormwind Dock Worker|F7N;e&
Stormwind Orphan|F6T:H(
Stormwind Royal Guard|G7*97.6k9V(6k9G&6{9A%749W%7<9M%
Stranglethorn Raptor|(-D:4(-J:?$-=9`$-89t$-V9V$-I9^$-C9l$-29Z$-F9y$-29i$
Stranglethorn Tiger|(-462$-^6[$-:6;$-f63$-v6%$.69,$-L6)$-C9'$-)6)$-^5t$-x97$-g5}$-n5r$-C62$-L9-$-;6)$.09C$-_90$-L6o$.'9=$-S6D$-K6:$-U62$
Stranglethorn Tigress|(*@7L&*M7;%*^6}%+'7M%*n7^%*z8%%+z5y%,Q5P$+,7.$*g7;$*d83$,)6D$*O7.$*w81$,Q5t$*C70$*B7>$+y6+$,b5b$*o88$,A5a$*u7k$+e6,$+?7k$,O5a$,'64$*m8($+$7r$++7{$,96D$*V7}$*}7Y$*T7d$*X7r$+58*$*a7-$,X5{$,b5s$,o5a$*h7E$*[7X$+M7>$,`5O$*u7/$
Stromgarde Cavalryman|FJb3)%
Stromgarde Defender|FJa3*&Jb39&JR3H%JY3U$JF3K$JG3`$Jd3K$
Stromgarde Troll Hunter|FJ^3A'JT3N&JE3Z&Jh3G$JB3K$
Stromgarde Vindicator|FJ`2})J`3S%JQ3a$Jh3=$
Suffering Victim|FSV)6&
Summoned Zombie|AT_+Q%
Surena Caledon|F325`$
Susan Tillinghast|FS/8G$
Suzanne|F5N:f$
Swamp Jaguar|(2$/W&1y/H%2'/A%1i.@%1X/Y$1R/u$1C/_$1^0;$0v07$2E/e$1f/C$1)0;$1^/J$2A/E$1o0`$1f/U$1H0&$1u/1$130R$2H/w$1u0A$1t.N$1f/2$21/m$1l0.$1c1'$1m/*$1q0N$1.15$1+0L$1}08$260,$1m/:$1w.s$2B/T$2&.Q$1A/l$2%0K$260;$1n/n$1+0t$
Swamp Talker|F/r-u$
Swampwalker|71{0}%22.j$2-0z$2,._$2>.H$2+.w$241($2%19$2+10$2%0t$
Swampwalker Elder|72=10$2=1A$
Swift Brown Ram|(?@4F$
Swift Brown Steed|(Lm6U$454=$
Swift Gray Ram|(??4J$
Swift Green Mechanostrider|P?T6T$
Swift Palomino|(Ln6V$424C$
Swift White Mechanostrider|P?S6U$
Swift White Ram|(?>4P$
Swift White Steed|(464=$Ln6V$
Swift Yellow Mechanostrider|P?T6T$
Syndicate Assassin|FRO7K+R379'RJ7@%R97F%
Syndicate Conjuror|FJ42q&JN3*&J736&J33&$JE3:$JE2v$
Syndicate Enforcer|FR>7:&RR7G&R37F$RX7W$R,7N$RH7N$R@7-$
Syndicate Footpad|FOe5t(Nx6f&Oa5k$Ok6&$O+6a$
Syndicate Highwayman|FLe2?(LL2T'La2d&Lx2c&LR2F%Li2q%Lp2D$LG2D$Lz2T$LO2=$
Syndicate Magus|FJ631'JE2p%JQ2z$
Syndicate Mercenary|FLs2V(LT2N'L^2^%Lg2a$L_2G$Lk2F$
Syndicate Pathstalker|FLm2X'LR2O&Le2_%Li2I$
Syndicate Prowler|FJF2r'J=35'J62q&JF35$J02z$JI3&$J33-$
Syndicate Rogue|FMK3z&M_4N%MD5C%M85@%MA4#%MN4;$MX3q$M[43$M*58$MC4.$
Syndicate Saboteur|FQs6&&R667%Ql6-$Qb5x$R@6c$
Syndicate Sentry|FRD6f*Qd5t*Qq6+'R36;&Qc6I%R76p%QV5g$Qx6?$QM6*$QD5t$R)6A$Qa6.$
Syndicate Shadow Mage|FMG3y(M[4H'MV4+'Ml49%M;5H%M`41$M@4+$Me4N$Mh4($Mi3s$ME5;$M/5;$M>51$Md3g$
Syndicate Spy|FPw5M)P}5a(Q*5s&Ps6#&Q)5R$Pl5V$Po5h$Pc5v$Q+5H$Q*5g$
Syndicate Thief|FJ:30+O[5s)Nx6d(JP2n&JE36%JP3(%J82s%J238$N{6n$JE2m$JB3#$J12}$
Syndicate Watchman|FML4+)Me4+(MH4@(Mb3t(M^4H(MN3q'Md4:'Mj4Q'M@43&M>57&Mc3h%ME4$$MO4K$MT47$M<3u$M75B$M.57$
Syndicate Wizard|FPx5V(Q.5X&P}5h%Oe5u$
Taerar|01G74$
Tamara Armstrong|FLZ6c$
Tamra Stormpike|HK74l$
Tangled Horror|71t.:$0W-2$0R,R$2-1@$2>-T$0V,p$1e.0$28-t$03,z$0j,J$2a-B$2[-W$0@,x$0Q,}$261J$2C1:$1=.4$2@-4$2C,}$2418$2/.6$2..($0O-;$2Q-3$2D1I$1Q.9$
Tara Coldgaze|FNT5f$
Tarantula|(3e2a%303:%3D32%3v2L%3M3)%3P3;%3V1a$3T25$2o3/$323($3T2{$3{2X$3a3.$3R2J$2o3%$3=3#$
Targ|FPN7E$
Tarren Mill Deathguard|FNv5f*O&5a'O(5r&NR5d&Nl5_%No5R%P)5L%P25W%O#5}$NW5p$Nv5F$No6%$O-5Q$O(5D$Nb5v$
Tcha'kaz|(NI1/$
Techbot|PA':_$
Tempered War Golem|7;(3M%;$39$<=3)$;93@$<B2z$;33H$
Teremus the Devourer|.-o/u$
Terrorspark|69>1n%8Q4'%8a3<$8z2:$8^3e$8`3L$
Terry Palin|F4?4N$
Tethis|()s9G$
Tharil'zun|G45/U$
Tharynn Bouden|F4(8S$
Thauris Balgarr|J8a2+&9'1Z%9#2J%8s3&$9(2w$
Thaurissan Agent|F9122$9)2n$8r2?$8o2*$9&23$
Thaurissan Firewalker|F8j2)%8k27$8n3($9$2K$8Y2&$8e2L$
Thaurissan Spy|F8c2)%9%2u%9'1[$9'2<$8u2=$8v1h$
The Behemoth|J:#5h$
The Husk|;U[1t$
The Reak|YP(-F$
Thelsamar Mountaineer|F?y/m$
Theresa|FSf9B$
Thief Catcher Farmountain|G@x5[$
Thief Catcher Shadowdelve|GA%5Z$
Thief Catcher Thunderbrew|GAo4p$
Thomas Arlento|AUK97$
Thomas Booker|FDa61$
Thorium Brotherhood Lookout|F<S4{'<X5/%
Thrashtail Basilisk|()87d%)Y7O$);77$)67R$)#7<$)@7Q$)47.$)%7R$)37=$)H7=$),75$)r7V$
Thule Ravenclaw|FQs:;$
Thundering Exile|7K30S)K80F%K<0P$K40b$KF0P$K%0a$
Thurman Agamand|AW(;;$
Thuros Lightfingers|J3:3n%3%7`%4R9p$4X7M$4e9Z$4_9j$
Tilli Thistlefuzz|FAF4u$
Timber|,@+8^%?x8f$
Timothy Clark|FDN6#$
Tirisfal Farmer|FUU<()UO<8$UX<M$UX<@$
Tirisfal Farmhand|FUf<$%UX;x$UQ<G$UP<&$UY<0$Uc<7$Ud<E$
Topper McNabb|F6':7$
Tormented Spirit|EW7;)$
Torn Fin Coastrunner|FKv9*(Kf8j&Ku8>&Kd8V&Ki8G%L<9<%Km8s$Ks84$L093$KU8t$KU8Z$L99-$K_8C$K^91$Ka80$Kr9>$KS8I$L+9*$L%9@$
Torn Fin Muckdweller|FKn9%'Ki8B'L993&Kc8Y%L19,$KR9$$Kh95$L99M$Ka8v$L.9G$Ki8l$Kw8@$
Torn Fin Oracle|FL,79'K{8$&L#7+%K}7Z%L$7A$L06x$LB7/$Kq7?$L17x$Kp7_$Kh7s$K{7K$L08+$
Torn Fin Tidehunter|FK}7Z'Kw8$&L*7A&L$79$L)6o$L;6v$L07-$Kq7n$L=70$Kh7c$Ki7M$Ks7K$L97%$
Torn Screamer|AWQ01&WQ-a%X-/H%Wc-D$Wk/O$X*/a$Wx/T$WF.j$W4.}$WP0&$WR.s$WG/u$W>-5$Wc-4$WX0:$X#/?$W/.,$X/-^$X1-P$Wj--$WE-`$
Torren Squarejaw|F?j/e$
Town Crier|F1&4v$
Trade Master Kovic|F;P54$
Trained Razorbeak|(OY20%O@1p%OQ2&%Oa1X$
Travist Bosk|FSm9O$
Tunnel Rat Digger|FA'/q,A8/m%@t/l%
Tunnel Rat Forager|FA$/g'@#0W&AJ/q%AI/c%
Tunnel Rat Geomancer|FA,/p*@y/i%@n/p$
Tunnel Rat Kobold|F@#0Y)A[/S&AF/q&AF/b$A#/f$
Tunnel Rat Scout|F@g0d'@y/g%A@/i$@Y0X$@s0U$@X0M$
Tunnel Rat Surveyor|F@s/v&
Tunnel Rat Vermin|F@e0d'@#0M'AB/`'AZ/`&@Y0Y&@r/g&AO/o%AE/w%A>/M%A%/O%A4/U$@x/[$@-0S$A`/i$Af/W$@N0h$Af/w$Ah/L$@k0s$AZ0%$@v0j$@M0Y$A+/Y$@f/f$
Twain|F5v:5$
Twilight Dark Shaman|F<35p&;z5u$<463$
Twilight Fire Guard|F</64'<'5t&<X5P&<<6B%<36'%;o6=%<X5{$<X5f$<95k$<)6M$<65u$
Twilight Geomancer|F<W5n&<_5`%;y6S%<+6:$<06L$<Y5P$;r6D$;v67$
Twilight Idolater|F<X5S'
Tyler|FSy9E$
Tyrion's Spybot|P709W$
Undercity Practice Dummy|PSo9P&
Underground Pond Credit Marker|U/=2u$
Unliving Caretaker|A/O2m'/D2$%/<2-$/325$/>2F$
Unliving Mossflayer|AST/'*SH/($SY.t$SZ/3$Se/*$
Unliving Resident|A/?2b)/G2I'/72V&/>3$&/O2r%/J2&$/Y2y$
Unpainted Mechanostrider X|P?R6U$
Unseen|A0^9:*0A6P(/y5^'1X4`&0P9?%0S9'%/P5W%0:6b%0#9V$
Unseen Servant|ATo+e$TP+N$
Vagash|F?e4`$
Valdred Moray|FM&<j$
Vampiric Duskbat|(TT;0&Uf7h&Uu77&T^:D%Sx6p%Sk7)%Td7v%Ts;Q%V}8O%V<6>%TP:b%V'6l%T96R%T;7-$V<7U$Sk6n$TI6[$Sc6^$T/6Y$T[:`$Tx7m$TX6^$W/7G$TG6m$TP;V$W'7s$T-;<$T4;E$T3;&$V+6+$VL7Q$SV6G$U176$Vp7O$VK5d$Ts6g$UQ62$TG6F$Vl8^$S^6o$VJ6($T:;,$T%;1$Tm:Y$WA7-$T`:}$V06:$Vi7k$Ui6g$V07@$TY:m$TW6l$TN:/$W87c$V;5R$W%8:$Uw7i$W.7{$WQ8.$W@7i$
Vejrek|F>Y9R$
Venom Mist Lurker|(SD5R%Su5>$SB5>$SW5G$S150$T&5y$S@50$S@4y$S[5n$Si5w$S{5p$T45I$SA4i$SX4p$S15>$SS4Y$Sk5G$SP5a$T+5@$SQ5R$SR5.$
Venom Web Spider|(/{9Q&1'9g&2J5U&/g9N%109r$0Z9m$2a6C$2M6:$2@58$2G5$$2P7%$1}8{$1E9z$2U6`$2M6($2)87$2F5G$2&97$2G4o$2N6p$/{9B$2C7L$2V6Q$1N9p$2-9D$2N5s$244b$
Venomtip Scorpid|(7q0B$9$/p$98/}$7{0*$7g0?$9?0/$9G0($8X/t$8R01$9k0O$9F0D$
Venture Co. Drone|A/N9p%
Venture Co. Foreman|F*17%$
Venture Co. Geologist|F-$6p),Q6c&,m6W&.G9F&,K6K%,W6O%,m6G%-46X%-@6O%,h66%,x6.%-(6w$-(6W$,S66$,H64$,w6=$,i6j$.@9Y$,P6r$-*6<$-$5z$,Z6x$
Venture Co. Lumberjack|F-#6h$
Venture Co. Mechanic|F-)6x',{6l%.E9H$
Venture Co. Miner|F.H9C*.A9Q&.D9b%
Venture Co. Shredder|P,T6[$,t64$,`6?$
Venture Co. Strip Miner|F*.7)*)}7+'*<7#&)u7$&)d6}&**7:%*870$)p6x$*$7=$
Venture Co. Surveyor|F)d6}$)v6}$*&73$
Venture Co. Tinkerer|F)t6}%*#70$*;7&$
Venture Co. Workboss|F-$6k$
Verdantine Boughguard|.Pg,e%Pz-E%Qt,S%Pz,J%Q3-+%Q1,A%R'-,%QQ,[%Py,z$R0,5$Pw-4$Qq-H$Q/,U$QD,a$
Verdantine Oracle|.QA-=$R'-,$Q0,V$Pz,z$Qq-H$Py,J$QE,b$Pg,f$QQ,[$Qt,R$Q2-,$Pz-E$Pv-4$Q1,B$R/,5$
Verdantine Tree Warder|.QA-=%QE,a$R/,6$Q0,U$Py,y$Pw-5$
Verifonix|J(U8#%(k7u$(e8,$(R8=$(G8#$
Veteran's Training Dummy|PV#(C&
Veyzhak the Cannibal|J1i,q$
Vicious Gray Bear|(N)4v&Mr7<%Mg63%MX6J%M?70%Mw7^%MA6x%L}6B$MU6q$N(76$Mi5=$MW7^$Me76$Mm7,$Ms6_$N/6k$Ms7o$Mz6}$N*4X$M,7<$ML6l$MK7_$M[7l$MB6B$M44E$M_7?$Mi6B$Mw6r$N*7X$N=6Q$MD6V$N16Y$M;6P$Mi7Z$N:6_$MT66$MQ74$
Vicious Night Web Spider|(UE5r'UX6(&U464%UV5g%UM5H%U@5_%UE5j$Uk5k$U/5c$Ud5@$UG6($UK63$U96A$Uk5}$U`5N$Ub50$UZ5Y$U&5t$UA5P$UZ5F$U65y$Ud5c$U(5j$Ut6)$Ud5t$U75X$UY58$
Vicious Owlbeast|FN80z&O<0x%NV1#%OJ0+%Np0t$O{/h$NW0.$Oq/o$Ne0w$Od/n$OO/v$OB0J$NY0I$Nu0/$NV0q$O2/s$O?1)$OX18$O20V$Nd0,$NF0j$O10)$
Victor Bartholomew|FT-8a$
Vigilant Gargoyle|AUt(O&V+(?%Uy(?%V0(N$
Vile Fin Lakestalker|FRE96+RN9B)P-:.(PB:8'P-::&R%9W&RB9x&R*:B&R89=%R'9i%RD9f%RK9K$RP9.$P7:*$P@:G$RD9+$R<:?$R5:H$RE:)$R49q$Oo:'$R*:/$PN:G$R4:8$R=:3$R79a$
Vile Fin Minor Oracle|FV6<z(WP99(WN8p(Wj89'V3<?'WV9G&VH<L&WC8^&WW9,%W^7;%Uw=U%Wg7r%VK<6%V:<>$WQ9#$V*<4$Vq<8$WD9($VA<6$V$=3$VT<@$WM8c$V6<M$V,=+$Wa9N$V;<X$V+<z$
Vile Fin Muckdweller|FW^7;,WC8Y(WO87'Wg7{'We7['Um=[&Wc8=&WL8W%Wf8/%WY7P$Wb7G$WG<&$Uw=M$V^<8$VK<8$Vw<'$WR8C$WY7s$Wb7j$V<<9$V5<Q$V><K$Vx;a$W?;z$WE8I$V;=$$VE<@$Vz;p$VE=+$WX7a$Wk7O$WW8K$V+<K$
Vile Fin Oracle|FRF9F(PK:E&RA9V&R>9@$R6:)$P2:)$Ot:.$P>:?$R?9i$R.9z$
Vile Fin Puddlejumper|FV,=(*WQ9F'V<<?&W`9L&V/<M%WT9.%WU8m%VH<M%WW9#%V7=$$WH9%$W>8s$VB<2$VV<<$WL9:$WP9Q$
Vile Fin Shorecreeper|FQ=8l(Q&8w'QC8{$Q29&$
Vile Fin Shredder|FRj:N*Rh::)R$;9(Rb:h(RB;+'RQ:s'QR;I'Qe;?&RE:y$Ql;5$Ro:-$Qr;>$R7;?$
Vile Fin Tidecaller|FQO8Q.Q=8i+Q/8u)Q68Q'QJ8C%QZ8S$Q38g$QC8^$QJ8f$Q:8G$QQ8`$Q19.$Q;9.$QD9)$
Vile Fin Tidehunter|FRg:2)RA:})QW;G&R9;8&RK:p%RA;3$R[:g$Rf:X$Re:@$
Vile Priestess Hexx|FMN-@$
Vile Slime|UUQ1c'UD1O&U[1e$U:1B$U11H$UO1K$U81S$
Vile Tutor|FT[+O*Tj+D&Ts+Z&T{+F%Tl+f$
Vilebranch Aman'zasi Guard|FM&-X(M:-P'MK-I&M(-d%Ls-T%M:-a%M9-,%N6-W%M/-O$M*-r$MJ->$MA-:$MY-N$M8,f$
Vilebranch Axe Thrower|FN;/*%NW.S%NP.>$N/.r$NI/+$N?.i$Nb.d$
Vilebranch Berserker|FN(,m(Mu,T'Mw,D%N>,k%Mt,i$NA,u$
Vilebranch Blood Drinker|FM=,U(M1,o'MR,L&N7-4&N9-I&Mv--%MP,y%M6,c$M.,w$ME,s$NN-6$Ml-7$Mt-K$
Vilebranch Headhunter|FN*,X'N',C&N2,b$
Vilebranch Hideskinner|FMe,^%N&,z$Md,C$M[,K$MA,Q$Mq,s$N1-'$N9-.$NA-R$NB-'$ML,n$ND-C$MV,d$Mk,j$
Vilebranch Raiding Wolf|(MW-8&NM-H%MH-4%Ma-H%M0-($MD-*$
Vilebranch Scalper|FOd+z'P=.&&O{,P%OX,4%PE-w$NW.@$P),Y$N>.}$Ow,b$NZ.r$NI.H$N-.b$N7.q$NF.=$Of,.$NP.j$
Vilebranch Shadow Hunter|FMs,w&N&-%%Md,F%NG,}%Me,e%Me,V%N5-$%N#-C$MT,S$Mq-:$NK-;$
Vilebranch Shadowcaster|FM{,k&NG,o%My,[$Mp,b$Mq,E$
Vilebranch Soothsayer|FNA.Z)N6.N&O`,)&PB.$%Oy,W%NX.c$N7.l$NO.N$NI.y$NA.r$NY.G$
Vilebranch Soul Eater|FNK-3%Mw-N%MB,u$Mk-;$M2,u$M3,^$MB,L$Ms--$M}-;$N>-G$MP,I$MD,X$N;-5$
Vilebranch Warrior|FNO,Q)N5,C'N?,L&N:,W$NP,@$NY,l$N0,T$Nb,d$Nh,x$
Vilebranch Witch Doctor|FND,J%N-,?%Nn,s%N5,Z$N/.[$N4,L$
Vilebranch Wolf Pup|(N*,`%N(,D%NJ,s$N3,s$NK.g$N:/)$NR.S$NI.y$N-.f$Mv,R$N4,C$NE._$
Vinna Wayne|FNz5V$
Volchan|>8z1C$
Vultros|,/E:c&0P:T%03=6$0I:C$1H<C$1;<N$0?<o$0B<A$1F<7$2g;k$1J;o$2k;I$0O<=$
Wailing Ancestor|AW`:6.WG9w'WN:;&WP:%$W99u$WI:2$W<:D$
Wailing Death|ASm1W)Sa1l(T%1i&Sr1v&T#1^%Sd1U$Ss2)$
Wailing Spectre|A/22((/>21&/<1x%/U3$$/M2Y$/N2%$/:2G$/W2b$/C2c$/b3$$
Wandering Skeleton|ATV3^$
Wandering Spirit|ATd7:&Tg7,%Tv7;%Tu7,$T`7F$Tp6p$Tv6}$Tb6v$
War Golem|;<e/4$=f.u$=E.b$
War Reaver|79#1w&8m2F%8x2^%912n%9,2M%9&2)$8t1o$9)3$$8g23$8m1}$8w33$9-2@$8`2N$8m2u$
Warden Belamoore|FNt9.$
Warlord Thresh'jin|JXK*P$
Watcher Bukouris|F1*5($
Watcher Fraizer|F0z4x$
Watcher Hartin|F1/4u$
Watcher Jan|F1&4i$
Watcher Jordan|F0p4x$
Watcher Keefer|F1(4y$
Watcher Keller|F104`$
Watcher Mocarski|F0o5%$
Watcher Paige|F/z77$
Watcher Petras|F1(4k$
Watcher Royce|F1)4V$
Watcher Wollpert|F0t4a$
Wendigo|F?F7G*?c7R)?Q7v)?O7S(?17Q(?Z7j'?$7Q&?G7`&?Z7`$?j7^$?97[$?b7x$
Westfall Woodworker|F0i;P(0k;`&
Wetlands Crocolisk|(Dd5-&FO2N%F+2;%Fh2t%DR4z%Fj39%Fk4o$FS1v$EJ46$F.1z$F[2v$Du5)$F@2[$FC2>$Fn4<$DN4j$Fs3b$F'1i$Fh2`$Fn3.$Fx3u$FL2k$F61N$FZ2V$FZ3:$Fc2E$DE4c$FK3C$F`3/$Fo2g$FB2($Fy3J$DD4w$FL2y$FN1Z$FU3($F[4<$F>1e$FU4E$FE3e$F72E$Fj3n$FM32$DU50$Fv4^$
White Mechanostrider Mod A|P?R6U$
White Riding Ram Mount|(?A4I$
Wild Gryphon|(N;4>$M^3F$
William|F659q$
Winifred Kerwin|FT-8_$
Winstone Wolfe|FO,3b$
Winter Wolf|(@%8`(@,7,(@28^&?Z7$&?q6V%?{7.$?E66$?Z7D$?b65$?M60$?n6=$?-6A$
Witch Doctor Mai'jin|FNH1/$
Witherbark Axe Thrower|FI_/9(If/V(JR.S'J8.B&J$/D&J>/(&J*/B$J4.;$J://$J'/2$IX/e$JP.r$JJ/#$JS.B$J^.Y$
Witherbark Berserker|FJ23D%J63O$
Witherbark Broodguard|(Mn0G&Mk/{%N*0L%Mu0J$NS/k$N'0X$N004$NW0%$N;/c$N70&$Mn03$N#/z$N#0@$N@0*$N6/o$NN/u$
Witherbark Caller|FN>0@$M{/j$Ms/t$NG/K$M[0;$
Witherbark Headhunter|FI9.o(IH.t'I*.f'IB.a&I,.x&Id.h&Iv.Z&J-.V%I(/*%Ii/B$Ii/d$Iy/;$Ir.}$I`/J$JC.N$J:.G$
Witherbark Hideskinner|FNy0=)Nv0I&Nj0S&Nx0i%O*0D$O)0N$Nz0X$O*0b$
Witherbark Sadist|FMb0;&N;0>&M}/l&ND/K%ND1'%N*0A$N#0N$Ms0$$ND/m$NU/z$NX/o$NF/w$
Witherbark Scalper|FN{1C'Nw1/&O31E%O-1'$O212$Nl1*$O)18$
Witherbark Shadow Hunter|FI..}*I+.l'I:.b&I;.{%
Witherbark Shadowcaster|FKz2>$Kh2`$
Witherbark Troll|FKq2$$K<25$KP29$KO2U$
Witherbark Venomblood|FN{0B'Nu0W$No0;$O)0U$Nd0P$
Witherbark Witch Doctor|FId/7'I9.o&J5.B&It.X%J*.Q$I^.{$JJ.Q$I{.g$J>/($IG.t$KZ2P$Iy/2$I,.h$J-.e$Ka2e$KR2Z$J&/E$If/X$J9.P$I2.y$JK.b$Ih/)$IA.c$
Witherbark Zealot|FNz1;&O/1=%O)10$O)1J$Nl10$Nt1)$
Witherheart the Stalker|JN*06$
Wood Lurker|(@3,@%@=,b%@G,d$@>,m$@O,U$@0,K$@E,S$@M,m$A).#$
Woodsman|FXH,8&X[,2%XM,P%X8,G$XX,R$
Worg|(S<9w&S?:A&S2:I&S59j&SG9h%S):5%SA::$S09q$SD9t$S,:'$SR:+$Oz<n$S-;4$S::1$Rx:8$OX<y$Oi<^$Rs:N$Ox<E$Rr:B$P.<U$
Wretched Ghoul|ATT<k.TL<W,T_<`'T><X'T_<q%Tg<j%TT<W$TQ=&$Tf<P$
Wretched Lost One|F/j0B$/P0I$/S03$
Wright Williams|F6F9Q$
Writhing Mage|BK*:)$K%9q$K::.$K<9j$K49p$K5:#$KM9w$
Wyrmkin Dreamwalker|-1&,0$1,-y$16.)$1F.'$17,,$0x-m$0l-A$
Wyrmkin Firebrand|.DR,t&Dp,t$DE,y$D5,m$Df,}$D;,b$D<,t$DD,i$DN,e$
Yarlyn Amberstill|F?;4W$
Young Black Bear|(>>7}&?D7-%>E7X%>A7l%>q70%>W7)%Bm46%?C6b%>n93$>k8t$?T77$>Q7A$?f7F$>H8K$?n7>$>Z8s$?:6S$?:78$?37>$?46B$>P7s$=j7U$>a9.$>L8X$
Young Black Ravager|(/a6W&1r5B%0,6F%0/6R%/^7$$068O$047*$/H8}$096A$/J8l$/K9/$/l8_$/u8{$255X$0883$0?6+$2#5Q$/g9;$0F6#$/M7A$0+6v$0*8N$/{8Z$/t6o$/R6_$/Z8T$0*7k$/o7$$0,9>$006g$018i$078?$/X8c$/l7E$0-7V$
Young Fleshripper|(2N;b%2><'%1u;}%2I:m%1R;i$3*<S$1`:j$2N<)$1H;R$1b;4$2G<>$31;E$1b:u$2_<X$3#<J$2V=;$3.<.$23:w$1a<($1z;[$3G;%$3+;_$1}:e$25=+$2b;y$2N:Z$1b;N$38<c$2e:t$39;p$2c;<$2+<X$3$=*$
Young Forest Bear|(3:6c%4I4x%444.%2Y9+$3A88$3-9n$3D3u$3v4)$3;6I$4<5r$413z$2s8/$3;4z$388&$3T5c$3N7($3#:9$2X8t$3&7m$4-5u$2P:0$3=60$3O:K$406L$304$$4+5?$3I5($3N8,$3N7m$315N$3P7B$4*6o$2u7F$3G6I$3F4`$4@6<$4J5[$2u4I$3I7u$4V4U$3?40$3/8E$4?42$4&54$3#4l$
Young Goretusk|(1?;Y&20:t%2{;f%3L;'%1V;O%2&=O%1T;z%1^;`%2$=<$2y;=$2==1$1I;E$2N:d$2h<a$2K<Z$1t;v$2T;N$1u:k$3:;6$1P;<$1k:W$2Y=.$2i;w$2h:Z$2A<l$3&;E$1e;5$24<Q$2E;q$2A:p$3'<8$2+<y$2><L$2j;i$32;`$3(<&$
Young Jungle Stalker|(*/8l%)}9'$)u8x$
Young Lashtail Raptor|(,L9)$
Young Mesa Buzzard|(K(.l%L,3m$M>2q$Km/c$Kk0c$L)3)$L:3:$Lz3-$L>2{$KJ3j$Ka4$$Kr/'$Jk1P$L-.g$KM.<$K;.l$JM1G$
Young Night Web Spider|(U'=6+Tr=>*U)=G'Tw=-&U2=.%U4=?%Tr=J$Th=A$U.=M$U,=#$
Young Panther|(-e7((-a6s%.-6y%-x7:%.I8*$.>7p$.&6o$.P7Q$-[7{$-a7`$-m6l$-h7i$.@7/$.@7O$.'7-$-W8:$-M8:$
Young Sawtooth Crocolisk|(1<03%2,/_$25/9$1P0H$1p0E$2.0*$1^/u$1I0>$22/M$1g0M$2#0E$1?0$$2/0@$1K/g$1M/S$2;/i$2$/q$2$0$$28/z$
Young Scavenger|(T/=3%TP=(%T{<p%T[=/$TY<y$T?=0$TF=6$T4<Q$T{<J$U(<R$Tn<n$Tf<{$U3<x$T)<Y$T2<a$
Young Stranglethorn Raptor|(-D:9%-C:.$
Young Stranglethorn Tiger|(-o85%-x8N%..8W%.08f$->89$.E9($.,7@$-f8L$-Y8B$-T7P$-_7V$.=8v$.,8t$-J7X$-K8)$-f8+$.>7<$-48?$-U7o$-u7p$
Young Threshadon|(@8.q%@2/-%?H.($?o.5$?n.%$?^/)$?_.,$?:.c$?n.I$?}./$?[.r$?^.`$?n.j$?_-y$?).X$?,.F$?'.n$?m.X$@Q.m$
Young Wendigo|F>u7O'?H7x$
Young Wetlands Crocolisk|(FC0z'C</K'C7/a&E[0w&D,/y&C&/c%E40N%CR/T%D^0(%E84}%Ch/f%Dx0>%F.1*%F:3q%FN0i$Ev10$FD3v$Dt5P$F+3n$E45H$EB0e$D^5[$C)/t$Dh04$E)5$$E(06$Dh5N$En1'$EJ4b$F62m$Ec4+$DN/w$Cy0,$EF4r$FE4)$E=5B$F<1:$F,2u$F#0y$F138$Et3j$Es3Z$FI1=$F.2_$Di/}$D</o$Ds5%$E}30$E84n$F.3*$F,2L$D95O$Dp56$En3w$Do5F$F%16$
Yowler|F5k2/$
Zaeldarr the Outcast|ASX/*$
Zalas Witherbark|JI2.}%I=.u$I7.h$
Zandalar Enforcer|G-G;r$
Zandalar Headshrinker|G-H;s&-_;t$-V<2$->;h$-7;p$-S;q$-^<%$
Zandalarian Event Generator|U-D;x$
Zanzil Hunter|A(57N$)#8E$
Zanzil Naga|A)-89&(17F&)$8;$(=77$(*7X$(M7'$(E7E$
Zanzil Witch Doctor|F(>7F&(07P$(L7X$)(8=$
Zanzil Zombie|A(;7R')*8@'(176$(H7.$
Zanzil the Outcast|F(77J$
Zaricotl|*;2/t$;i/z$;F.I$
Zekkis|E1u,v$
Zem Leeward|F4V27$
Ziggurat Protector|AV{-Z$Ws->$X).K$X(.s$X5/P$W2/.$
Znort|FLh/9$
Zul'Brin Warpbranch|JXW*1$
Zul'arek Hatefowler|JO(0<$Nk1/$
Zun'dartha|F1?/($
Zzarc' Vul|F/07p$
]==]

BN.CREATURES[1] = [==[
"Plucky" Johnson|F4x2l$
"Squealer" Thornmantle|F=a:V'
Accursed Slitherblade|JF3DZ$
Achellios the Banished|J8.9v$
Acidic Swamp Ooze|U:v3;&;=3>&;A3+&;W3V%;*3F$;53P$;i3r$;M3H$;M3)$:v3Y$;+3Y$:u3J$;F2y$;g3f$;+3+$
Acolyte Fenrick|FDA3G$
Adult Plainstrider|(Be>v%?6;B%?;>(%?2=P%@Z>)%?(=n%?w=p$>w>m$AB<0$@E=R$>Y>H$@G:`$>b=[$?*=#$=z>d$AQ=^$>7>H$?;<[$?6>9$Ah;[$@i>G$?[=u$>u>($B0;h$@f=I$>c;;$>l=+$?*>O$?6<M$@;>)$?T>7$Ay=L$?@>I$@N>N$?f>P$B`=%$>Y=o$?U=f$@f=t$@^>V$@+>I$@C>X$>O>c$>}>G$@5={$?d>'$B0;I$Av>b$AT;I$A;<a$?;=a$?h>?$?w:l$AL=H$BH>k$?+<m$?o<0$>u=x$@-;h$?w=`$
Advisor Willington|FK52%$
Affray Spectator|FAf1b1
Agal|Fe5B/$
Aged Kodo|(DACc&F/D<&@gBh&DpBR&BtC=$B{CU$BWCQ$B[CA$BzC1$AfB[$B_Cp$C%CD$
Akkrilus|6Lp>Z$M$>-$
Alexandra Blazen|FM:-'$
Alliance Silithyst Sentinel|G28Ay&
Alshirr Banebreath|6QO<*$
Alurmi|F.<0t$
Ambassador Bloodrage|E9`7b$
Ambassador Malcin|A8f7L$
Ambereye Basilisk|(BBEQ%B0E_%BiES$BcEb$B&Ei$A{E`$B.Ep$B=F#$BPEa$BWEQ$BBE^$B7F1$
Ambereye Reaver|(BXEB%BLEV$BXE`$BCEq$BJEA$B6F6$BVET$
Ambershard Crusher|7B7Es$BAF$$
Ambershard Destroyer|7BGER$BHED$
Amie Pierce|F<81<$
Anaya Dawnrunner|AV^>U$
Ancient Kodo|(BOC?$BcCc$BXC.$BnCK$
Ancient Protector|<dkCO$dpD-$d3@[$
Ancient of War|FdaD?$
Andre Firebeard|F/_.}$
Angerclaw Bear|(Q=92'Ri;6'R?<%%Rp;#%QP:U%R6;u%Rq;;$QN;3$R,:[$Qd9W$Q^;3$RV;q$RD;*$R_:n$Qo;6$S0<1$Rx<S$RT;+$QC:f$Q_9L$R4:f$Q[;E$RG:e$QB;+$Q#9H$Qh;O$Q^9a$Rb;$$S0;p$QR;=$Qn;E$Q8;5$QR9D$Q;:l$RO:l$
Angerclaw Grizzly|(YF:F'YX9X$Y%8K$Wk9M$Wt9y$X[8,$Y&9z$YP9N$Y>8R$X09^$Xv8g$XM9T$Ws9F$XC9O$Y%:0$Yc9P$Xo98$Y>8:$Xv8T$YK:S$Z(9L$Y,9o$Wd9h$Wd9v$YL:6$X29J$X(9F$X79U$Y18m$XZ8C$XR9L$X)9g$Y,:;$
Angerclaw Mauler|(S`;J)Ux<E(Ss;Y'V+<N%Up<;%Sr;F%WH<4%S[;U$Ur<O$Sz;f$VV:m$Vq:[$U1<3$Y*;,$SH;N$TF;k$SJ;>$Ta<H$Xm;E$V6<G$W4<.$Y#:R$X,;p$X[;$$X6;v$
Anguished Highborne|AXq1r&XN2k&Xf1n$Y.2W$YF2>$Xg1Z$Y$2x$Xg2U$Y&1e$Y&1Y$X^2r$Y?2U$
Antilos|,PN2<$
Antilus the Soarer|,62Bj$
Antlered Courser|(L_@}&L:@e%LW@v$N(An$M9B$$N8AT$K:@e$N%A^$MEA[$Kr@a$KG@6$MjA^$KS@&$N-Af$MwAd$Ln@z$MgAP$LJA($Lm@l$Lw@u$
Apothecary Cylla|F<,43$
Apothecary Falthis|JQI=E$
Apothecary Quinard|F0}@2$
Apprentice Boulian|FNs4Z$
Arash-ethis|,<ODX$
Arcane Chimaerok|)4SGD%5pGa$5WGk$62Gu$5@GO$47GN$57GG$5HGX$
Archery Target|P;n1''
Arctic Riding Wolf|(Y^0t$FP3`$
Arkkoran Clacker|FR/)i&RR)3%QE)[%R6)H$RM)>$R_).$R&)h$RO)`$R%)W$Qw*9$Q8)a$R_)=$R&)$$RA)?$R@(u$RW)h$R-)P$R$)y$Qn*/$Q{)F$
Arkkoran Muckdweller|FR()8%R5({$R/*)$QL)q$Q`)^$QW)J$Qy),$RN)M$R5*2$RW)X$RX)G$RE({$Rb)N$QK)M$R6)Y$Qx*)$QJ)e$
Arkkoran Oracle|FQE)X(Qe)R%QG)E%QR)`$QW)T$Qh*5$R**)$R/)i$Qx)M$QV)F$Qn)x$R$)C$QB)n$Qa)B$
Arkkoran Pincer|FQP)W)QH)c%QY)l%Qf)^%Qo)6$Qf*,$Q:)d$Q;)J$Q`)K$Q9)T$Ql)L$Qt)>$RX)9$QK)q$Qw)r$
Armored Scorpid|(Gv3%&Ge2A%H72n%IE01%Gz1&%H)2T$Iq0f$Fq2L$Fi2%$Hf/v$G41d$GF2g$I3/n$FM28$Hb/j$HW1-$IP/w$GI2Q$Gv2p$Id0M$G(2%$IC/}$Fz1T$G+1p$Gr0g$GO24$HF1t$H}1Y$HP1V$F}29$HM0'$H+1D$FU24$Fl28$F}2d$HT/i$G{04$GU2`$H:08$H92_$H<1f$G-2F$GQ2y$Fn1t$Hi2-$Ib0n$He/Z$Hu/m$I?/[$H52&$Hn1Z$I./^$IN0l$H*1;$Gj10$Gy1;$G)1d$
Arnak Grimtotem|F9#8#$
Arra'chea|(DD<)$
Ashenvale Bear|(LP<-'M{;'&M5;=&Mc:G%M+;u%JJ7b%Nr:V%Lz<V%Mx9h%Mr:7%Nz;n%OB<C%My:O$Lr;>$O#<'$L/;w$N=:E$M&;1$N39o$KB8D$L+<D$La:u$Or==$LW;T$Mn;C$JZ7s$LK<=$L`<@$ME;f$L6<C$L%<+$Ly;O$Lg;v$K97m$Mi9i$N6:e$K{<a$Ni;b$My;J$N.:Y$My:t$OA=^$Mi:T$Lr<?$LO;P$O*;x$Mn9X$MK;K$L@<l$N3;S$O/<5$Mb9N$K47w$M%<($J67r$M_:U$M9;k$L/<o$N{:C$Ob<Q$
Ashenvale Outrunner|FL(6I&Kb7'%L16u%KL7B$Kl6C$L96B$L(6g$KM74$Kq74$KJ6{$KW6c$Kr6X$L)6>$L-7#$L56_$Kr6w$
Astranaar Sentinel|FLQ:X'N:<z&N(<s%N#<d%NP=2%N<<l$N@=+$
Athrikus Narassin|FZv;v$
Auhula|FO&4r$
Azshara Sentinel|FN22{%
Azurous|/WN/Y$
Azzere the Skyblade|,>s8M$
Bael'dun Appraiser|F@{?5,A+>}&@u?/$
Bael'dun Digger|F@v?-)@x?<)A+?7&A+>n&@w>s%A.?/$
Bael'dun Excavator|F:e7l+:w7h(:a7^':[7v&:y7u&:W7T&:Q7R%:k7[$
Bael'dun Foreman|F:e7j(:u7l%:k7c$
Bael'dun Officer|F:y77,;(71$:v7J$
Bael'dun Rifleman|F:x79-:z7H&:o7L$:k7B$
Bael'dun Soldier|F:z75-:p7>&:q7G%:{7P%
Barak Kodobane|FFV9-$
Barrens Giraffe|(HV6V%F&3?%CH8k%CZ8s%CA7I$GG8f$C)7U$B(5P$HV6E$EY3D$E79?$B85N$Bt7j$B=62$BQ6P$Cm5A$CX51$IR3g$DT4b$DV4S$C97:$C*4)$G89+$C;8U$C>5[$Fu9H$En41$D54B$C-5r$GN8R$C>5H$Ga8f$J'3.$C44#$I45h$Bu6^$DW8z$Ga5/$F89h$H=3w$Bs77$C+9#$GX4h$HM5O$Bz5&$H(4($D)4;$CB56$E?9t$BU5Y$E(:($DV4?$Br6C$EH4;$Fk9>$G{55$I%5s$C%8m$Bu7{$D;9,$
Barrens Guard|FJ*7`)EA:.(EL:&%J$7P$It7U$
Barrens Kodo|(;c8d*>'8:'>>7q%
Battleboar|(>?<'$>&;y$<};<$=p;y$=g;q$=3;M$=_;V$=L;h$>&</$=L;V$=;;E$=T;`$=3;`$=+;%$=T;N$>7<0$=x;`$=U;q$<};M$=_;h$=K;E$=3;,$>G<0$=3;=$>?;p$=g;`$>?;`$>.;`$>7;h$<v;4$=o;i$=+;4$>7;y$=;;U$=x;p$=D;M$=o;U$=x<'$>E;h$=D;`$>.<'$=;;h$<};,$=+;U$>&;h$=+;D$
Becanna Edune|FNW?z$
Befouled Water Elemental|7Kx:P'L/:B&L5:}&L-;9%L1:T%Kr:;%L2:e%Ko:t$L&:t$LH;,$L%:_$LA:y$Ky;3$L*;.$LH;6$Kx:z$LH:M$Kx:h$L<;:$L6;I$Ki:I$L);$$
Benjari Edune|FND?s$
Berserk Owlbeast|F[X0?%[?/Q$^0/c$Vh/o$Vi1@$^1/v$[u/n$[V/e$[i/R$^40;$[X/Q$^W0?$[h/o$V,/t$[c0'$[q0E$[y0%$
Bessany Plainswind|F_96u$
Besseleth|(Gz@#$
Blackened Ancient|7HyB^$HlBv$
Blackened Basilisk|(J8B5$JOB)$K1A+$JEB<$Jc@p$J(B$$Ji@y$IABC$I(BU$
Blackfang Tarantula Specimen|(-l1k&
Blackfathom Oracle|FRk@L+RQ@*(RW?t&Ri@Z%Rb@f%RT@<%
Blackfathom Tide Priestess|FRn@N&RL@Y%RB@`%Rh@Z%RS@9$RV@Q$
Blackmoss the Fetid|;g5BL$
Blackwood Pathfinder|FWS>}*W4>v&Wc?%$W4?($
Blackwood Shaman|FSK>G%Sb>/%SC>%%
Blackwood Totemic|FZ&<X(S2>$&Yq<n$SU>I$TK>y$TP>j$Yr<w$SJ>G$
Blackwood Ursa|FS_>-(SA>%&SK>H%Sc>7$Sl>0$
Blackwood Warrior|FZ&<V+Ys<t)TI>y(TR>p&Ym<l$Z(<c$SM>I$SV>G$Sc>D$
Blackwood Windtalker|FWN>y)W7>x'WJ>q$WP?+$W_?*$W[>r$
Blazerunner|82,:>$
Bleakheart Hellcaller|2N?5h&N@5;%NI5d$N/5?$N75Y$
Bleakheart Satyr|2N>5c$N85R$NQ5I$
Bleakheart Shadowstalker|2NH5S)NG5H%N=5Q$N15P$
Bleakheart Trickster|2NF5X&N>5M%NJ5F$N+5G$
Blink Dragon|-N68^%Ne:U$
Blisterpaw Hyena|(0^4X'/t3o&0m4E%.u3`%.72C%/h3z%1@5=%0a4K$.o3q$002w$0C3-$.z4<$.s1I$0z5:$/22U$.?3e$/931$-U30$/(3U$0D3c$0X25$.l3d$1l4L$0y5y$/s1J$.N2E$/H2w$/a5W$..2%$.`3>$0@0Q$1G5{$.>2#$1e4D$071($.-1q$/f40$/K3-$-t1;$/(4.$/;1u$0F1^$0%2E$0}5#$.@19$1@6I$0D2W$1-3@$/I2h$0g59$0<3^$.K0q$.=4,$-x3A$0G4`$044?$0@4w$.s2U$.O2#$.V1m$
Blood Elf Reclaimer|FRv,3'Rn,V'S,,^&Rh,M$Ry,a$S),O$S8,Q$S1,G$Rh,@$S',?$
Blood Elf Surveyor|FR},8'Ro,[&Re,[$R},P$S0,@$S0,c$Rb,<$
Blood Guard Hini'wana|FK62&$
Blood Knight Honor Guard|FL%29%
Bloodfeather Fury|Fg<D'%gZCT$gECq$gQCk$
Bloodfeather Harpy|FfeCo&ewCG&f1CE%fDCP$fDCZ$f6C9$
Bloodfeather Matriarch|Fg#D0&gHCq&g5D*%g8Cs$gWCe$gAD)$gFCV$g*D;$
Bloodfeather Rogue|FfgCq(fKC['fgCd%fNCL%fTCb$f;CT$f,CH$emCB$exCI$f7CJ$f,CR$
Bloodfeather Sorceress|Fe}C7$e{CA$flCp$fDCe$fQC_$
Bloodfeather Wind Witch|Fg:D%&gJCO&gJCs%g$D7$f{D-$
Bloodfen Lashtail|(:@6;&:36S%:26>%::61$9[6,$:15l$9}5Z$9a69$:C6P$9r5d$9r5Q$9U66$
Bloodfen Raptor|(?43w%>^3N%>u4%%>w3r%>}4/$>_4N$?'3H$>k3e$?44:$?*4E$>W3[$>c3n$>h4+$
Bloodfen Razormaw|(:=6D(9Z6%$9i5U$9J6+$:+6K$9l5n$:-6%$9j66$:56N$9r6.$
Bloodfen Screecher|(?.4,&>t46%?13_%>j3w$?#3b$?73I$>T3R$?*3k$>j4C$>`3z$>m3G$?#4,$
Bloodfury Ambusher|FI&C*%I.Bw$HhBx$IEBt$I5Bh$
Bloodfury Harpy|FHnB[&H^Bi$JdAz$I2BH$I?Bv$HoC%$J:B%$HyB?$I3Bb$ICBk$I5Bq$
Bloodfury Ripper|FI)Bx$
Bloodfury Roguefeather|FHDC-&HMBC&H[B=$HRB-$HHBw$H@B<$H9BF$
Bloodfury Slayer|FHBC%%HDB*%HBCK%HTC'$H6C1$HUB3$HdB&$H=BD$
Bloodfury Storm Witch|FHHCN'H;CO%HIB/%HTC?%H?C>%HHC'$HJB>$HLC5$
Bloodfury Windcaller|FHgBc'I&Bv'I9B[&HuB>&I,BH&HvBa%HyC)%HrC)$HsBr$IABh$IKBt$
Bloodpetal Flayer|72C96&0h:Y%3y9T%1&:5%159y%4I9R%2>9I$4X9l$/b9>$0X9u$189X$2_98$0r9F$0r:d$3D9p$0l:I$1A:,$1f9L$0N9f$4B9B$4S:&$0Y:>$3`:m$1h9.$1Y9+$2S8V$3S:u$0h:+$3Z:M$3H:m$3i:t$4295$4#:Z$3h9M$4Q9t$1A:t$0s9d$2W8w$19:I$0g9P$1N96$0F9K$3H9Y$2*9N$0V:l$2/9($3k9V$429D$3Q:e$30:1$/x9W$1r9B$1*9/$1:::$1;96$1'9y$3R9R$2{:j$
Bloodpetal Lasher|73_8Z%2?7l$3G8e$3U8+$3#95$2I7Y$2p8v$3M8:$0`7i$368U$3B8r$4%8($2a9.$3*7i$3@8D$3}84$3/89$3A8W$2a7V$2j7Z$3K8L$4)8>$3G7w$3p8D$3Z8F$389S$
Bloodpetal Pest|U4t:r'
Bloodpetal Thresher|72s7r%318G%2}9U%2g91%4.87$3m8:$2l8'$3+9<$378l$0y8*$3K8>$1*7{$3Z9*$3e8K$3P8c$3A8($2O8m$3@87$2z9G$3x84$2b7n$3Y8*$2#7c$2;7Y$247O$2O7_$2F7P$3'8P$3292$2o8M$
Bloodpetal Trapper|72S;.%25;Q$2c<?$1v;E$0&;i$2K<C$01<:$1h;6$3I;k$0y<&$3l;4$3o;G$2n;1$0j;`$/n;N$3';t$2n<L$3U<+$1D<G$1U<G$3B<9$3<;2$30;_$0c;{$3{;y$0';7$3I;D$2r;i$0j<a$1t<t$3v;a$2c;j$3(;B$04<#$2<<f$0x<;$1^;($2R<W$3w;;$1d;D$2d;u$4(<($24;+$1O<r$4';C$0M<-$0`;Y$37<O$11;p$0<;W$2O;h$
Bloodroar the Stalker|J83BV$
Bloodtalon Scythemaw|(Id2Q%Fy2p%Hu2w%JM0=$J@0-$J'0H$J(0%$I,2s$Gx3#$JF0K$Fg3%$JW0W$F02n$JJ0&$Id02$H&2j$Ip08$Gu2[$J40Z$Ix2P$Ik1{$J=0>$H62t$HL3#$Ha2r$Fg2^$J0/q$Gf2u$F?3#$J&2A$HF2i$IP2+$G^2d$
Bloodtalon Taillasher|(DU-t%I7/s%Ck/7%H:1h%Fq2C$Gu0,$D3.r$B4.w$C9./$F}2@$Bj.2$H52($Ba/H$D>.d$Ie1#$C9/N$By.l$DP.@$Hd/}$Gx0w$D2.,$I@/c$CG.`$Hk/h$DL.1$Gm2@$Fx21$Fe2)$Bf.E$CW.4$D2-w$DR.)$Bw..$FK2M$G}1R$D_.8$Hz/r$G,1i$Gr1K$FY27$F}1u$I$/`$Gz1:$CD/C$Gy1)$B$/+$C:.m$Bn/H$CI.$$H22=$H402$CW.?$HW0,$Fw2Q$HF08$H,0o$
Bloodtooth Guard|FK.9p(KP9e(K>9p$
Blue Dragonspawn|.NX/J&NB.}$N./C$NX/;$NF/C$
Blue Scalebane|.MQ.O%MT.^%Mh.K%MY.r$N9.d$ML.}$Mb.V$NG.c$NU.O$NH.F$Mv.H$NG.W$M[/#$Mo.?$
Boahn|JDW7?$
Boiling Elemental|78@88&8N8T%8-80%7{8)$8J8J$8C8_$
Bonepaw Hyena|(DJC)(A^E>(E:D#&E?D.$
Bor'zehn|F5v4<$
Boss Copperplug|FJ=42$
Brackenwall Enforcer|F=c5w)=o5{%=a6+%=V5X%=g5l$=O5m$=U5d$=P5x$
Branch Snapper|;Ny;4$
Brave Greathoof|F>)=B$
Brave Lightninghorn|F>7=+$
Brave Proudsnout|F>.=2$
Brave Running Wolf|F>8=L$
Brave Stonehide|FK:2$$
Brimgore|/934w$
Bristleback Battleboar|(>-:O'>?:Z$>1:7$=?:w$=j:N$=L:u$>-;*$>&:d$=q:v$>7;4$>C:o$
Bristleback Geomancer|FAr8v'BH9_'@g6%&A(68&@*6j&@t6>%@Z6($@-6_$@%6M$@s6+$B79Y$B+9&$BM9M$@66g$@b62$?{6Y$Av9-$BD9m$B/96$Af9.$B>9Q$
Bristleback Hunter|FA*8y)@b8J(A48V(Ah8z'@b8#&BB9f&A}8z&BO9U&@p7u&Ap9*%@Q9'%@G6b%A'8[$A49-$Au8r$B<9a$@[6L$@O6p$@R8t$A28f$@(6`$@a6f$A:8D$@g6K$@}7l$@W6V$@T6c$B39O$B=9V$@F9,$@c8;$
Bristleback Interloper|FCb:w.C^:h*CQ:l'Cm:{&Cl:k%CT:w$
Bristleback Quilboar|F>3:J+>+;.*=_;%'>0:8&>0:[&>/:m&>%:F%=i:d%=i;@%>G:u%=y;'$=g;+$=p;#$>.;=$=}:b$=o:m$=T:p$>7;,$=e:t$=};:$=N;1$>=:x$
Bristleback Shaman|F=a:V'>E;'&>5:2%=s:O%>B:l%>.:A%>?:R$>0;/$
Bristleback Thornweaver|FA48J'@w6/&@)6T%@i6@%@O6Y%A&9%%A58S$@j62$@V61$@36o$A264$@/6x$@b6*$@76[$@b6`$@$6v$A88i$@W6n$@E6g$A48x$
Bristleback Water Seeker|F@f8E'@j8&'@U6c&@&6b&@Q9)%@V8?%A&6=%@S8v%@n7n%@p7y$@e5z$@l6)$@F9$$@b8S$@{7r$@y7c$@N8L$
Brokespear|JC45#$
Brontus|*;`8g$
Brood of Nozdormu|.01C/$3F@+$3R>*$/wC($/uA^$
Brother Ravenoak|HM`C?$
Brown Horse|(;Y1O$
Brown Ram|(Y_0t$
Brown Riding Kodo|(@&<p$
Brown Riding Wolf|(L^0g$
Brumeran|(Vz0M$
Bubbling Swamp Ooze|U;R3;%;X3r%;<3}$;(3a$;>3L$;F3x$:m3Q$;'3E$;?3)$;33?$;$3O$:x3/$;63p$
Burgle Eye|J?l2G$
Burning Blade Acolyte|FGG7h(H/7^&G[7a&GG7X&GM7O%H(7w$GV7p$GY8'$
Burning Blade Adept|FEFC<(ERB{(E.Bp%E:CA$ETC2$EBB`$EzBl$E8C($
Burning Blade Apprentice|FJ^0G'Jq0K&JZ0Z%Jk0D$JS0T$I#1{$Hy2.$Ji04$Jo0_$
Burning Blade Augur|FEqBi)E9By%E'C9%EHC,%E9C:%EgC%%EcBg$EsBy$E8Bh$EGBd$ETBa$ELBr$EACC$
Burning Blade Bruiser|FGI7k*GY8()G[7a'H57^&GJ7[%GM7O%H(7_$H(7u$
Burning Blade Cultist|FI/0T(H}0Q%
Burning Blade Fanatic|FJh0L(Hz2)'Je0>&J[0_&Jo0S%Jb02%JW0P%JW0F$Jj0b$
Burning Blade Felsworn|FEIBx*E@C7(E[Bu'E7By&E;C0$ESC+$DzC($E{Bx$
Burning Blade Invoker|FA,?m&A;?`%@t?M$
Burning Blade Neophyte|FHx0K%H}0X%Hk0N$I/0Y$
Burning Blade Nightmare|2A$?n&
Burning Blade Reaver|FEVBa'E<Bp&E&C=&EECA$E5C-$ECB{$EyBl$
Burning Blade Seer|FE7Bz$
Burning Blade Shadowmage|FEQBy$E@C;$
Burning Blade Summoner|FA9?e'@w?S%@r?q$A[CW$A.C3$A6Ca$@mCI$@zC7$AbC#$
Burning Blade Thug|FHe0M&Hs0J&
Burning Destroyer|7GzBt$GrBX$G{B>$G}C($H#Ba$H9Bm$H.B1$
Burning Ravager|7HxC9$H`B=$HfC'$H^C@$HWBt$
Caliph Scorpidsting|F0n1:$
Cannoneer Smythe|F@83:$
Cannoneer Whessan|F@U4($
Captain Andrews|F<.10$
Captain Fairmount|F@X3[$
Captain Flat Tusk|HF82W$
Captain Thomas|F<115$
Captured Sprite Darter|-9Y@>/
Captured Stallion|(A$?o%
Caravan Master Tset|FP:.C$
Carnivous the Breaker|JW3>m$
Carrion Horror|(BcCf%BbCI%BkCV%B_C6%B{CX$BuCe$BjC5$BsCs$B`CQ$BsCJ$BDC2$
Cenarion Botanist|FM^BF$McB2$MGB*$MKB6$
Cenarion Dreamwarden|F[y5E'[n5:$
Cenarion Hold Infantry|G3,@*,32@6)2{@)'3>@0'34@C'2}@M%3=@=$
Cenarion Outrider|F2VBq'0IAC'35>C'
Cenarion Protector|FN68^+
Cenarion Scout|U3*@P$
Cenarion Vindicator|FN58^%
Centipaar Sandreaver|(0@6g%/r6R$/h7,$0*7.$016Q$/S7($0P6g$
Centipaar Stinger|U/x7*&/p6V&/d7;&0b6W&/S7+%0F6o%/F72%0$74$/774$0:7#$/:6y$/f6j$0N62$0-6h$0o6k$/w6:$/{6g$/q6o$0^6F$/u7:$/U6O$0Q6g$/c6;$0*6@$056;$
Centipaar Swarmer|U/E6c%0'7A$/Z76$0T6J$0Q6u$/m7&$/q7F$0%6_$/o6N$/96y$/x6E$/Y6_$066K$096u$0-6S$/M7($/`7K$0i6L$/Q6B$0D6a$/_6N$
Centipaar Tunneler|U0@6Y&/u6n$/k6d$/T6q$/p7*$0(7&$066n$0V6X$016J$/N6N$/z75$
Centipaar Wasp|U0Y6f%/z76%/G6O%/e7/%0&6t%/g6E$/:6t$0>6D$0l6p$016O$/h6m$0%6N$/U6y$/u6}$0W62$0T6t$0E6:$0O6C$0*7+$036x$0A6g$
Centipaar Worker|U/z7%&0[6Y%/{6t$/p7*$/071$/z6E$0*7;$0`6=$036t$/`6j$/t6[$/`77$086C$0+6N$0K6n$/g6[$/o7;$
Charred Ancient|7HwB_$H)B`$HSBM$
Chestnut Mare|(;V1P$
Chief Expeditionary Requisitioner Enkles|F26At$
Chief Sharptusk Thornmantle|F>3:C$
Chieftain Bloodmaw|FYw8F$
Chieftain Earthbind|FK72%$
Chillwind Chimaera|(X)/^%ZY/T$[K0#$XH0=$ZZ/p$XW0=$Xh1E$Y00g$XW1'$Y-1($WW/D$Wk/A$Zg/l$WY/s$Wq/`$YD1U$X71t$Za/@$XD/Y$XN1y$Wb/e$X5/K$['/g$WV/^$XJ1h$Xu16$W_/;$[0/g$Y11K$Yi1r$
Chillwind Ravager|([n0z&[C1<%[Y1*%^n13$[:0Y$^w1H$[?1a$[}1V$WI0H$^i0u$_#1<$^H1$$[q1;$[q1m$[a1S$^X1?$[a1v$[m2-$WF0X$_+1)$_50{$[v0k$^[0i$^+2'$^*1B$^r0`$[P1f$[W1:$^G1:$VG0>$Ze0V$^41E$[_1D$^01.$[Y0z$
Chimaera Matriarch|(GsBS$
Chimaerok|)6%Gs%5/GV%4TGN$4uGL$5eGv$47G;$
Chimaerok Devourer|)6FGj%5bGc$5kGX$5PGb$5mGG$57GW$5FGj$5@Gb$
Chronalis|./N0k$
Clattering Crawler|(PK@f%QK@H$R;@q$RCAd$R+A($P6@s$QvAJ$PV@Q$P`@Y$QqAA$R5@i$Pr@d$OvA3$R4A?$PEAD$PY@s$QC@b$Pb@j$R4A0$R=A9$Pk@=$P/A2$Pl@q$QM@Y$Q<@j$P<A*$PRA2$R'@g$P`A#$Qf@f$R%AA$
Clattering Scorpid|(DP/e'DY/}'E20;&GD/f&D<0W&Di0<&D.0o%D?0w%G3/V%G#/f%G+/q%GN/f$DE0P$FW/V$Dw0H$E{07$D[03$F<0E$D20}$G,0-$DV0h$GJ/J$G5/I$FZ04$G'/L$F-0=$C}0F$Fe0$$CY03$Ec04$Fl/p$G?/S$EV0L$DE0j$Do0*$D40G$FU0?$E<04$FL0J$Fs0$$G@/w$F20Y$ER07$Fb/f$F60h$Dx08$EC0W$Fo/J$DK0s$Ff0>$G60%$G7/n$
Cliff Breaker|=T.)j$M=+N$MP,c$N%,P$T>)1$Mr,c$M`,/$T+*1$Mo-.$S,)w$Su)T$N(-_$T')G$T>*&$Ma-^$Ma.#$M(,b$Mo+}$Ns-b$Sf)g$Su)y$NH-b$Ml,?$MK-l$
Cliff Giant|=<UEJ&<rEX&=%Eu%<tEk$<lEA$<aEl$<oEL$
Cliff Stormer|(Ex<R%G*<Y%F[=-%FJ;^$Fc<O$Fx<*$F,<`$F(>4$H*?6$FU<p$FY<{$F$<?$H+>a$F?;j$
Cliff Thunderer|=Ma,s$N)-+$TJ+3$T:)S$M>.H$SR(k$M<,P$TB)p$NR,m$M>-`$N7-L$MM,C$M,,>$M&,p$SC*S$TN*P$ND.$$Mo-L$Se*,$Ss*A$TF)D$Mt,r$Sd*N$Np.;$MN-P$Mc,S$MB+b$TO*>$NX-r$
Cliff Walker|=Mo-n$TN*p$M_-=$St)4$M_+j$SD*/$O(.,$N(,3$ML.6$TT*)$Sd(Z$SJ){$Sv(o$Nl.%$Pr0V$Ss(I$MN-+$N8-r$N$.&$M),%$T*(^$N&-9$T=*:$PQ29$SU)[$N4,A$NJ-)$
Clintar Dreamwalker's Spirit|U[c5-$
Cloud Serpent|(7(7b$8x8C$7g8.$6_8+$6E7^$
Clutchmother Zavas|,/V:E$
Coast Crawl Deepseer|F9WEp$7hG=$9>Hg$9YEK$9DF%$;DF{$;pG&$:/F<$8lFB$:2EY$9sHT$8MHh$7kH($;4Fh$8wF3$9xEm$8%G-$
Coast Crawl Snapclaw|F7zGt$:7F#$8DFf$9HEZ$9EFA$;TFs$:;F3$8vFK$96F-$9oEY$9gEz$9}F3$9#FC$7}H>$
Coast Strider|=.209$-u0N$.E/V$-z0<$.60/$.R/B$-_0=$.%/w$-[0b$.8/g$
Coastal Frenzy|(VC@J%[)?C%[E?1$V'@4$VV@F$UL?m$^->e$[o>d$^8=x$UJ@5$[g>k$^+>Y$U3@Q$V3@+$[->b$U(@#$VY@4$Tq@C$V:@6$[-?-$^9>D$VX@($^)>-$U>@=$U'@H$[q>P$[`?-$UI@O$V'?u$Td@%$Te@F$T@@O$[*>t$[7?#$^:>-$Uk@6$[N>}$Uz@A$U'?n$V3@W$V4@H$^9=h$Ui?m$UW@,$
Cobalt Broodling|-Wz1-'Wq0T%Wr2)%Wt1d%W82@%W}1H%X&2&%X)0{$X&1S$WO1E$Wl1I$Ww0m$X'0p$
Cobalt Mageweaver|.X#2-%X-1G%Wd2&%X/1'$Wi1*$Wr15$WZ1)$WZ1P$WH25$X;1>$WH18$
Cobalt Scalebane|.WS0q$WA2J$X'2/$WZ2)$X)1i$Wr1A$X#1_$
Cobalt Whelp|-Ws2)'X$0x'WL2+%X21[%W52P%Wk1J$X(1S$W:2@$WH1B$
Cobalt Wyrmkin|.X&1v&X'1c%Wj1_%WC2.$WO11$Wl17$Wu0f$Wk2($X#1n$X(0o$Wb1T$
Combat Master Criton|F<112$
Combat Master Szigeti|F<.14$
Coral Shark|);20P$:p0y$:b1)$=t1w$
Coralshell Lurker|(O(,g%N6)>$R_'s$Ri(Q$LR,1$Nd+:$Mg)=$R3*Y$RF*n$NZ*;$Nj*/$QV-1$NG*n$Ri(@$MF)<$Rq(9$S1(@$S3'{$LS,t$NZ,Q$Ld-q$LQ+x$LL-#$RD'H$LC+5$M:)L$S''q$Ne,V$Rg(2$LR+W$NN*@$RE(1$S%(9$R4*H$M`+X$Lm.1$SP'}$N7)K$O',V$QH-,$MN)-$MQ+M$NQ)p$Nc+m$
Coralshell Tortoise|(Ta(Z$TE(D$Tw*l$T^(K$TL(K$T,()$To(n$T;(($
Corand|FeLE8$
Corrosive Sap Beast|UMgBM$M$Al$M3Av$M-BU$LwBN$MVBM$
Corrupted Bloodtalon Scythemaw|(Ik2V$I_2J$Is1k$F%2h$HM1o$
Corrupted Dreadmaw Crocolisk|(FD3;$I(37$
Corrupted Mottled Boar|(G[2r$J,1p$
Corrupted Scorpid|(J80b$Fk2x$Hd2v$
Corrupted Surf Crawler|(JV/q$IL/B$
Councilor Arial D'Anastasis|FK52&$
Cracked Golem|7ST?`&Sc?i&
Crazed Ancient|7OQ9B$Op94$PB9I$O(8f$OS8{$Nv8`$O;9<$
Crazed Owlbeast|F[y/j%VI/v$V,02$V_/u$Vr16$[d/K$V$0$$[{0,$^D0Y$V^1:$Vl08$^I0E$[F0.$^Q0X$VR/{$Vr/l$^+/[$[W/w$V}/m$[a/^$VS05$^:/s$[M/o$Vd1,$
Crusty|,F7F&$
Cursed Centaur|JBZF.$
Cursed Highborne|AW%>O)Vv>9&Vp>X&W'>>$
Cursed Ooze|US&<$(Rx<=(SR<&'SJ;m'SE<,%Rs<+%SN;x$S%<2$
Cursed Sycamore|76sBO$
Custodian of Time|.-x1O%.S2<$-i1r$
Cyclok the Mad|J.`5<$
Cyclone Warrior|70E@t$1I@^$1^AW$1_@P$0+B%$
Dagri|(NC<l$
Dahne Pierce|F<91:$
Daisy|F4y2u$
Dal Bloodclaw|FO}<[$
Dark Sprite|2e?A5'eAAC&e5AH$
Dark Strand Adept|FPQ=X&
Dark Strand Cultist|FPC=k'PN=e$PW=_$PW=M$
Dark Strand Enforcer|FPI=[$
Dark Strand Excavator|FPD=^(
Dark Strand Fanatic|FZr;{-Zs;j+Zj;g%Ze<,%[#;V%Zv;a$[&;t$
Dark Strand Voidcaller|FZz;t+
Darkfang Creeper|(:T4#&;@4c%<H5#%=%4V%<:49%:K4w$;p5h$;$5?$;55>$;M5&$==4`$=e4Y$;<61$<Z4C$==5'$;w5/$;g4}$<85w$;t4R$=-5P$=N4[$<Y4h$;'4($;K54$<f4C$=s4P$<260$<?4q$:K4#$;<5Y$;45d$<P4o$;V5r$<w5^$;=58$<24[$:h58$;847$;65s$;V4x$:m4$$<,5G$<Q47$<H5R$<`5w$;$5a$;^5M$:l3n$<A5Y$<j5E$<v4I$
Darkfang Venomspitter|(?P5b$<n1o$>05J$=:3H$<m2g$>/5($={5W$<z1y$>*3n$?53B$=D3Z$=y6,$>l2l$<z2O$>J2;$?:5t$=i28$>^2M$>G3m$=N3L$=b3g$=*2'$?63Y$
Darkmist Recluse|(>Q6X%>d6_$>O5}$>A6,$>N6C$
Darkmist Silkspinner|(>O6Q(>L6('>W6Q%>^64%>Z6@$>_6_$>_6*$>?6&$>L6=$>[5s$
Darkmist Spider|(>L6E%>T6R%>X6&%>W6c%>?5{$>d6Z$>d6#$>46+$>O62$
Darkmist Widow|,>c6U$
Darkshore Thresher|(Yh?v%Ye@<%YG@E%YW?t%Yh@+%Ve@J%Vp@%%ZR?g$Vg@/$Z@@'$W-@?$WQ?u$W^?p$Zg?O$W'?g$ZT?U$Y{@=$[3?`$Vo@Y$W?@X$ZB?[$Y7@&$XI@p$Zc?_$Y&@+$Y=@F$Z@?o$Yx@&$Y5@1$ZZ@,$YH@)$Y_?^$ZO>z$Xm@A$W3?y$YJ?a$Vw@:$Vy@D$Yz?o$W/@N$Y)@<$Z/@,$Vt?t$ZP?x$
Darkslayer Mordenthal|FKc6J$
Darkwater Crocolisk Specimen|(-V2%$-e2($-}2$$-h1q$
Darnassian Protector|7eAE9%e1Dx%e2E0$
Dart|,>k4*$
Daughter of Cenarius|FMeB>%MWB0$MBB-$MUAt$
Deadmire|(;=4.$
Deadwood Avenger|FZ18l%Yw8I$Ya8G$
Deadwood Den Watcher|FYS8G)Z,8o)Yz8Y(Yj8C(Yo8g'Y}8J&YZ8Y&YM8;%Yu8;%Z*87%Yb8H$YG8K$Y{8C$YB8?$Z+8U$Z/8`$
Deadwood Gardener|FQ+:`%Px;+%Pm:Y$Pb:u$Q-:q$Pm:i$Q1;$$Pb:^$P}:f$
Deadwood Pathfinder|FPk:Y$P};-$Q+;*$PX:u$Q&:h$
Deadwood Shaman|FZ#8G$
Deadwood Warrior|FPo:a(PV:j'Pr:h$Pb:b$Ph;&$Q(:n$Q(;+$Q2:R$Pk:R$Q+:b$
Death Flayer|,FR2a$
Death Howl|,R,:V$QL9:$RD:M$
Death's Hand Acolyte|F55:J)5C:J%5.:G$5#:J$
Death's Head Cultist|F9B7T%9J7y%9d7[%9n7J$:+7[$8f7d$::87$::7{$9j80$8z7[$9<6v$9q7n$8g7I$
Deathclasp|)/N@f$
Deep Dweller|=-30K$
Deep Strider|=:cEQ$;EF>$8mDw$7XD5$9@Df$7'DU$8nDP$
Deepmoss Creeper|(Gi?i&Gn?Y&G8>`%Gf?I%H%?%%Gp>q$FX=`$GV?#$Gk?&$F0>=$G*>5$F:>0$Fa=r$Gf?6$H0>i$Ge>l$
Deepmoss Venomspitter|(Gv?q)Hw>X'H)?q&I:>h&H#?^&Hw>k%Gl?w%IL>b%H_>c%I+?v%H)?g$I6>P$J[?k$IT@%$I->K$IE?y$Jw?w$I3?%$I`?m$Jr@,$Jm?n$K/@0$JH@F$JH@`$J>@M$I>>V$JH@%$Ij?}$Jd@P$I0>[$JX@I$I,>s$I-?e$I1>6$JQ@d$Hk>a$
Deepmoss Webspinner|(H3?j'Jh<v&JQ<p&JV<W%J>>m%J5>x%J`<O%J-<L%Iw<a%J,<[%Jp=#$H/?^$JI>j$J&<5$JS>c$J&<n$JS<c$K#=Y$Jk<j$JZ=S$J>>^$JX=*$Iq<L$Iu<=$JZ=h$Ja<e$Jl<[$Ix<S$JE<c$JR=M$Ij<T$
Deepstrider Giant|=E#AT$
Deepstrider Searcher|=EbEv$
Defias Conjuror|F>r1q&=y1`%>'1V$
Defias Diver|F>u1O%>r1?%>`1[$=[13$=q16$?-10$?(2)$=r1)$>b1F$?71N$>u1s$
Defias Rummager|F>,1b&=w1h%=n1^%>g1j$=t2&$>s1g$=y1R$>{1m$>_2'$>m1{$>x1w$
Della|(Qp:;$
Delmanis the Hated|2Zi;g$
Den Grunt|FDj2&'Dm0z'Dr1r%Da1s$Dv0y$Dl1^$Db1&$
Den Mother|(YJ<h$
Desert Rager|71.AB$0JBI$/dAm$
Desert Rumbler|74xC(&4jC%%4HBu%4QC3%4WBu%4XBT%4RC&$4iB`$4KCA$4`Bh$4GC)$4xBb$4_BF$4_C/$2(@Y$4oBh$4qBR$4=By$2vC)$4wBp$4VBa$
Deserter Lieutenant|F;+/m&;;/l$;G5m$;95l$
Dessecus|9XA96$
Deth'ryll Satyr|FYY=L%Y:=t$Y_=s$YP=S$Y@=`$
Deviate Coiler|(Dg88$DT8;$DL7{$D@81$
Deviate Coiler Hatchling|(DJ8$$
Deviate Creeper|(DA81'DL8&%Dc87%Dp8/%DP80$DS8:$
Deviate Lurker|(Da7U)Dq7}%
Deviate Slayer|(Dn7e'Dv7Y$Dy7E$DQ7Q$Dt7N$DU7A$Do7F$Dm7<$Da7k$Dc7<$DR7h$
Deviate Stalker|(Dw7_$DU7X$DD8($DY8?$
Deviate Stinglash|(DP7P&Dn7i%De76$Dw7I$
Devilsaur|)3,8_$3$<7$0<9F$0G9r$387b$4$;q$
Devouring Ectoplasm|UD[7;%Dk7f%DU7^$Db88$Du7S$Dw7G$DP7g$DW82$
Diamond Head|J9%F6$
Diathorus the Seeker|2JS5s$
Diemetradon|(1*:W&0Z:1%1,9o%0x9}%0a:j%18:U$1j9I$/w9N$1@:C$1/:'$1/9@$1I:#$0M9W$3@9y$1U9B$3n:^$1#:C$0M9D$0_:W$1B::$1;9r$1y96$1}9J$3U9i$42:2$3X:Y$0h:9$2?9D$0Y9O$0L:r$0s:>$0`9u$0q:T$1@9.$279O$119W$19:y$2/92$1@9f$0}:{$1A:-$11:5$119-$1#9U$
Dire Mottled Boar|(EN0Y&G31M&G^0,%Gl07%Ey0R%Fs2G%Fk1T%Gd/}%E{0*%G02:%G<1y%E*0_%HR0=%H(08$G>19$FL0g$Gz0I$F<0^$G#1o$G>1l$F90j$Ez0d$EE0?$H00D$H-0%$G41:$E:0`$GP1Z$H91o$G}2O$Eh0($H(2b$F_0@$Gw1d$HP0J$H20i$GC1B$Cn0[$Gz28$Fh0G$Ff2D$Ej0I$G$1C$G62+$E/0N$Fp0U$GZ12$Dn0D$G(11$GP/z$Ef0^$H306$HB2$$Fw2U$H@0f$FX21$Et07$DE0_$GN/^$DL0n$
Dire Riding Wolf|(L_0g$
Dishu|,GW6i$
Doctor Weavil|G?&/X$
Doctor Weavil's Flying Machine|U>t/`$
Doomwarder|2AxCG$A3C#$A4CP$ADC-$
Doomwarder Captain|2@^CD&@nCJ$@cCP$
Doyo'da|FK21C$
Draconic Magelord|.Mm.H$NA._$NN.R$MZ.U$MR.}$
Draconic Mageweaver|.NF.T'Mx.M&MP/)%NT/1%NU/B%Mw/7%N>.l%M_.M$MN.r$NO.H$N%/B$N5.Z$
Draenei Quartermaster|FNz4l$
Drag Master Miglen|F4s2S$
Dread Flyer|(CNBU%CeBR%D.Do$C;BZ$CYBw$CuBE$BjB,$C}DZ$CuAo$CtDb$CCB$$C2B4$BxDW$CUBE$D#B,$CcD6$C7DY$CdB7$CfDS$DNEJ$DNDf$C1DE$CKDr$BuAy$D6D`$C`Db$C#B<$C@DG$CIB6$BgDE$C,B%$B_Av$CJB`$C&DE$Fo@W$CnBx$CxCL$DYDo$ClDL$CPDb$CkAp$CXC2$CIB@$DKE$$D>DT$CkD:$C_A}$
Dread Ripper|(A(BF$A@B&$AgB#$@OBz$@sF5$@OBa$ABBG$A1B5$A#B($AKB5$
Dread Swoop|(B_A=&BC@}%Bj@p%C8AJ%E/D8%Bu@N%EHCm%E$D#%F(A.%C2A1%B7@r$C1A^$B0Co$BmAZ$Dg?d$A}A7$E@BN$B<@T$ApDM$C,@k$EIA`$DrD0$F_BI$DND$$EvC;$FCD<$FfBb$DxE/$B-C($F7Bt$Dq@I$EH@r$Dy@<$B}A($EID($EkC1$ABE+$ASDD$B;Bp$E`D?$E;DM$D=Cu$AbAA$ElCL$B6Af$E>Cw$B7D_$DVCZ$E8Ch$F5DC$DjCJ$EeBE$D=Bk$C(@U$FSD($FCB,$G/CZ$DpB3$F4Bi$E(CY$
Dreadmaw Crocolisk|(G*3@&Hz34&H23;%F835%I03+%FR3C%II2u%HH38%G638%Eu3(%EQ2x%I)39$J)2o$F+39$FI36$Hm3-$I>3'$Iv2s$Hg36$IN3*$Ee3'$Dn2h$H[3.$DN2[$D_2f$Fn3:$EH2r$Gw39$IT2y$H.3F$E&2j$FE3A$F_3=$F%3-$Gd30$Fv3@$
Dreamroarer|.>nC?$
Dreamstalker|.Of3G$
Dredge Striker|(3G?2&4.>q%4J?u%4B@.%4#?Y$2v>h$3<A>$4p?j$3(>-$3I>7$2o>K$3I?p$3R?i$4f?4$4S?7$3IAj$2`>q$3zA{$3M@-$3sAn$3%@f$3m?;$44?}$4RAV$4Y@&$2}>r$3:AS$3+?%$3Z?H$3b?a$4/?*$3s?R$3cAK$4g?s$3V>4$31=y$30@{$4H??$2M>P$3sB+$4S?B$4`?_$4,?F$3?AG$3I?f$3Q>[$45?p$4H?`$2}A'$4h?T$3EAS$2w>B$4DAh$3Q?D$4-?W$3S>F$3f?$$32@i$3cAA$2n?8$
Drogoth the Roamer|;>T5,$?,5I$
Drysnap Crawler|FA4GY%@kF}%DuET%A$Fx$DoEc$@yG'$E.ET$E/E{$A^GP$ADGd$@[G+$A)G^$DgF$$AoGG$A;FZ$@zFm$A+Fq$E7Eg$EHF#$@iGY$
Drysnap Pincer|FA3GC%A_Gh$@`G>$A)G6$A%Gj$A1G($E:Es$DxF#$@lG7$DpEt$E@Ed$DiEk$@oFg$A&Fn$@WG4$E0Ek$DoF*$EHEv$
Drywallow Crocolisk|(>+51'>f3N%=;2B%>r4R%>&59$=l5S$>b4C$>15q$>%5j$>c4Q$>-5c$>75[$>R3}$=v5R$>c3c$>U4?$>S3o$=w5c$
Drywallow Daggermaw|(9o3c&:Q4E&:^4m%:=3s%:T4Z%914?%9q4}%9[40%8t49%9^3A%:v3p%:D4$$;p3}$9c4#$9;4E$9M2m$8p4O$8b3a$:05($;L3o$9k2}$9k4Q$9_5N$9O3V$9c37$944,$9Y5Z$:p4=$9Q4X$9W2x$9F2{$;E4B$934a$9v4`$9$4,$:J5($;Y42$8n4*$;G4)$:[4;$9q3.$9Y2k$;:4'$9k5H$9*4f$9n3I$9s2p$9h2f$:T3_$9Q5O$9`3%$9d3Y$;+3z$8j3j$9V5=$9?43$9b4V$:I3d$9r46$9O42$
Drywallow Snapper|(<v5+%<`6*%<W5E%<>50%=G5,%<D5q%<V54%<A4b$<:6&$=+4k$=D6)$==56$<B5z$==5{$=p5($<R6/$<i4j$<N5h$<Y4{$<G4V$<o4t$=K56$<v58$<n4W$=:5Y$<95S$=35u$<O68$=>5I$=T51$=&4{$<84V$<54h$=`5*$<T5S$=;5p$<74z$<X5b$<T4R$<:5C$=w4u$
Dune Smasher|=+H6-&+46*$+<5}$+<63$
Dunemaul Brute|F/+5b&.e5J&.H58%/%5=%/55F%-L43$.I5r$,Y5H$._4y$,'5H$.P5%$.r5#$,'57$/#5p$,H57$.s5.$.C5}$-L4#$.85N$.@5F$.c5p$/*5M$.+5w$
Dunemaul Enforcer|F//5S&.z5j&.C5v&.F5B%,@5?$,@5P$.h5F$.75i$-T4+$,H5Y$-33u$.`5m$.)5t$.85S$-:4C$,85k$.p5+$.c5Q$
Dunemaul Ogre|F,75H$,Y57$,@5/$,@5c$,'5Y$,P5/$.Y5<$.{5H$,/5/$,}3t$
Dunemaul Ogre Mage|F.O5/$-T4<$,P5@$-*44$.k5Y$.l57$-<43$
Dunemaul Warlock|F-D3t$.s5l$.W5b$.P5P$-;4#$-+4D$-24<$.c5&$.I5`$,}4+$.k5M$,Q5c$-C4<$-24L$,75'$,Y5Y$,/5c$
Durotar Tiger|(D@-t%Az.x%BS/6%C>/H$D:.9$B`/2$CY.Y$C1.%$DU.?$B-/&$CG/=$Bh/;$B,.j$C/.c$BV/S$Bp.X$CX.&$D;.$$C2/K$BO/B$Bj.c$C[/D$D`.%$Au.l$DF.'$CR.b$CP.P$
Duskstalker|,be@G$
Dust Stormer|74eAn&3dC5&4NB-&3OC5%3nCM%4GBI%40C<%3`CE%4YA{%3}CM%44>R$4CB<$4:B6$3I>F$3kBp$4`B6$42B;$4(C2$4&?^$4*B{$4VB>$4EC7$4;BD$3Q>}$3XC)$3/A,$3lC&$3vBy$3dBx$4L?)$4EB-$43C&$3uCC$3tC0$3}C'$3tAh$3C@&$3JCG$4;CA$4,BD$
Dustwind Harpy|FHE12'HP16%HE0v$Hs0u$II1&$H[1Q$Hf1_$HS1Z$HC1^$H:1Q$I'0m$I/0r$
Dustwind Pillager|FHZ1@)IT1*&Hv0c$H{0n$HM10$Ib1*$
Dustwind Savage|FI20F&I<0>&Hw0>&I:0W%IU0[%IK0B$IP0N$
Dustwind Storm Witch|FI>0a(Ia0b(I90I&IN0[%I[0X$IN0G$IG0<$
Dying Kodo|(BnC[%D?Cb$BoB}$@dBi$BGC*$C(Cf$BpC1$F7D9$ByCm$BKBt$BhCJ$BjD$$DrBT$BZD*$
Eck'alom|;L/:2$
Elder Ashenvale Bear|(Lk8Y&Lt8$&NZ6l&NA75&MC89&M&8V%N-6}%N67D%N;7T%M28&$M#8d$M)7X$N>7i$M=7P$Mw8B$MW8<$L@8L$LM8Z$M580$Me89$Lr8g$MX7H$Mh8C$NQ6}$N76n$M$7i$Mn77$NH7)$
Elder Cloud Serpent|(7.5g(775w&6x5j%7*5X$83:U$7H5l$8X:s$8O:H$7{:@$6x5C$7V6>$7D5>$7@5e$
Elder Darkshore Thresher|(^_=@&^o=2%TD@^%S^@_%T1@Y%[p<f$SQ@5$T%@N$^)<@$^n=>$^a=2$^s;x$S3@i$[r=M$Ty@f$_#;Y$Tb@`$Sw@W$_%=0$S8@^$U/@V$
Elder Diemetradon|(0o;I%1E<b%0H<I$2);'$0U;P$2<;#$0d;o$3'<0$0Y;,$2p;U$1R<m$0g<&$1d<H$/r;<$06;*$1*<@$3u;M$2F<H$2y<7$2;;y$1';v$0+<3$2_;5$0d;)$1J;+$31;>$10<H$03;o$0G;&$3(;5$2N;V$2q<A$3K;z$0p;7$0X<#$/c;C$1[<P$0<;6$3J</$0w<Y$2q<-$2';8$1g<v$1Z;=$10<7$1S;&$07;G$07<B$0i<:$2M<Q$1;;h$19;E$
Elder Mottled Boar|(Iq1b'Iq1z'J$1X'F,2h&Ik/m&II2&&IO1q%Gi2x%Fi2_%JS03%Ig01%H-2}%Hk02%Ie2N%IW12%IM2B%J,1m%Hn1z%IG1m$J+1Q$I3/r$I'3#$J+0h$HS3($Ib1e$G&2r$F+2x$FF2o$Ip1K$Hv/^$GP2o$I{2-$Hx1c$I?1f$IM0$$Fd2z$H^2g$J)11$IZ1A$GF2>$J70L$I{0_$Ig2m$J90.$J@0`$H;2Y$Fb2L$Ix/{$Hl/q$G#30$J@/w$Jd0?$J)05$G62M$Gc3)$I6/S$IX0-$I4/f$J20U$I.1d$
Elder Murk Thresher|(;y2w$<E3'$
Elder Mystic Razorsnout|HFG4E$
Elder Nightsaber|(fdC,%g<Ca%f2B4%fNBD$g/Cl$eeB'$f$B=$fMB5$fWB=$enB.$enC)$fqB5$
Elder Plainstrider|(BB<0%Bq<V%C=:{%Cz<A%D[=b%As<3%Dg<t$C0<@$?Z:b$Ct>7$BV</$CI<C$DH<T$A2>9$Cz>k$AS>E$@N;E$@9;^$Bj;D$C%<=$?f:J$C0;$$D#=C$CO;s$Bv;v$?w9p$Cu>&$Dt=E$@Q:{$DD<{$CO;2$Cb;l$D)>5$Db=*$C3:g$C};N$@q=p$Aq>7$Df=H$Ds>$$DC<'$C[=T$A[<@$C%;M$Cx<($?M:f$BX='$BM<O$Dx<H$E#<v$C<<p$C-;C$Dh<@$DK=l$DG<q$BK;`$A_<s$C,<t$BH;{$?T:J$
Elder Rage Scar|F;MBP&;DBY$;PBi$
Elder Shadowhorn Stag|(M^6n&MT7)&O89:&LM8&%LG7O%Os92%Ng8j%L47N%O'9+%O=9Z%Lb7o$OK9a$LL7a$O^9K$Ll7G$O28n$P+9j$O@9z$O[8s$P09X$PP9X$PU9N$OL8a$N{8B$L07b$PF9M$Of95$Ow:6$N_8s$Mu6F$L97z$OM9s$P%9=$MM6@$PF9>$L@7q$NX8Z$O{9s$N78:$L97W$Mb6E$LZ7I$N+6D$Ow9g$Ns8x$PA9x$PN9l$P99F$Mk6:$Lg7Y$OY9,$P49m$O$9<$N{8`$O39K$O78^$P6:'$Nt8P$P$9M$P.9:$
Elder Shardtooth|(^`1:%^s1=%^h0r%^R10%[-0^%[F1Y$[;1.$VY1?$^b1F$[41_$^01j$^?0v$Vq0g$^B1&$^u1($[J0t$^e1+$_/12$[y1=$[70J$[q0`$[v0p$[N1$$V10m$^%1%$[F0L$Zj0Q$[s13$[V1n$[U1.$^/1L$[O0i$^P1D$WA0I$[i1n$_(1I$^&2($_(0w$WC0=$^t0x$
Elder Thunder Lizard|(ARB2%A@B%%AYF.$A(E}$CAA}$A0B9$BkB4$C1DM$@>D@$A2E{$AaB%$CtDM$C^Db$@-CQ$@PDK$@`Ba$@bDJ$CTCB$@OBl$CuBY$@?CN$CeBC$@>By$B`DM$@MC,$?pCF$D,D_$?xC@$CbCR$@FC5$C=@-$@wB=$@^FE$CvB.$CCBN$APAv$Fp@X$ACB?$
Elder Timberling|7gWBM'gTB?$gIBV$gAB`$gIBF$g@BM$
Elenna Edune|FN)?f$
Emerald Riding Raptor|(D)0.$
Emeraldon Boughguard|.Od36%OR3m%OJ3:%OK40$Oe3[$
Emeraldon Oracle|.Oe3[$Od36$OT4%$OI3:$OJ41$OR3m$ON3X$
Emeraldon Tree Warder|.OM3X%OT4$%Oe3[$OK41$
Emeriss|0>BCA$
Encrusted Surf Crawler|(JM/c%J,/a%J>/b%JH/n$I}/R$JR/y$J[/q$Jf/v$Jl/d$
Encrusted Tide Crawler|([W<`%[o<=$[E<d$[h<Q$T+@:$[s<Z$T%@J$Sl@@$T2@E$[}<P$Su@6$[s<H$[><k$[=<Y$
Enforcer Emilgund|JD5=u$
Engineer Whirleygig|JIG59$
Enraged Feral Scar|F8/C7&8'C,%7yCF%7xC6%8-CB$8QBr$8FBy$
Enraged Panther|)949u$
Enraged Reef Crawler|(DuEq$E?EY$EEE}$E5Ei$DgF($EQEn$EsEP$E*F.$EdF)$EdE?$DzEb$DfEZ$EWEX$
Enraged Stone Spirit|7HfBN$HbC#$
Enslaved Druid of the Talon|FbBC7'
Entropic Beast|7VC;M&V<;b%V?;C$V'<+$VG;o$V$;u$V`;j$V;;p$V_;v$VU;E$VY;a$VR<)$
Entropic Horror|7VU;3$VT;U$V3<'$V=<($VK;y$V?;<$
Erk|FFI6T$
Everlook Bruiser|FYX0n+YV0a(Yh0d'Ya0X$
Expert's Training Dummy|PLP0d'BO=h%dvDE%
Faelyssa|Fe2EC$
Fallenroot Rogue|2R^@C&RL@%$RP@2$Rk@W$
Fallenroot Satyr|2R^@T'RM@V%RG@[$
Feathermoon Sentinel|F:+G(':KG?&:.G4%9uG-%:%GU$9sGC$9}GA$9bG,$:3G?$9gGG$9iG:$:/GR$9^G8$
Felmusk Felsworn|2Mg7s&Mq7}$N.7r$Mp7b$Mx7V$
Felmusk Rogue|2Mn7n%My7}$MV7u$
Felmusk Satyr|2N*7w&M}7S%M_7r$
Felmusk Shadowstalker|2MY7o'Mr7[%MZ7{$Mt7w$
Felpaw Ravager|(Xg9=$XL9H$Wo9V$Ws9g$X_9G$Y>9q$Xx9/$XT8O$YD9E$Xc8Q$XT8)$Yr9M$Wh9q$Wj:'$
Felpaw Scavenger|(S-;9(W-;v'W?::'WK:.&S3;C&WP:7$W4<$$Y&:q$W'<)$Tp<J$TN;e$VS<8$W7:J$VN<Y$Y,:J$VK<F$Ui<?$U9<H$XC;U$SB;6$U9<9$UZ<8$W-:S$U&<J$U^<F$Vv:V$W7:X$Xh;7$X%<($VR<O$X0;^$X1;=$X@;G$S@;E$
Felpaw Wolf|(QX9r'Qv;m'Qk:,&Qq:Z&Qe9w%Qz;A%QH::%R':N%Pn9H%Qo;h$QM9l$R$;x$R$:u$R#:9$Q8:I$RE:v$Ps9r$R%;V$Qd:[$QI9_$Rh<T$Qf:J$Qw;`$QD:0$R_<O$Pl9k$R-:l$Q;:)$Q+:)$RM;j$Q(9^$Qt:n$R7;*$
Felslayer|2M,?:&Li>8%M+>0%Lk>M%M1>`%M#?4$Lu>0$Lm>i$Ls>}$MD?A$MC>,$
Felstalker|2F31g'FD1a&F+1W%F:2&%FI1v%F,1y$FB1j$F:1v$
Felweaver Scornn|HJg0N$
Feral Nightsaber|(gcBo$g=C@$gSC<$gNBx$gfCH$gBC($
Feral Scar Yeti|F8CBN(8;C&'8IBb%8:BE$8RBN$8BB<$81C.$8'BH$
Ferocious Rage Scar|F;[C,';SB`%;qC,%;ZC7$;VBn$;GBS$;jBx$;GBI$;@Ba$
Ferocitas the Dream Eater|Fd{>k$
Fey Dragon|-LqB%$MQAb$
Fire Roc|(0U4n&0P4a&0m4R&/a4&%.r3L%/t3}%0_4e$0H4r$0r4K$/l1r$/Z42$0y4E$.k3Y$0'3u$0M4{$/p4+$035{$0,3k$.u3l$0X4N$125K$033b$.s3-$/Q4/$0<3j$0b3n$1.4($//2T$0g58$1;62$0H3u$/`2T$
Firecaller Radison|JS??0$
Firemane Ash Tail|-:.4L(:)5J':64i%:$4v%:;4X%9y5[%:>5H$9d2f$:*4'$9k4Z$9m4i$9p5f$9#46$8T4N$
Firemane Drake|->u/h$>^0M$>h/m$?000$>P0,$
Firemane Flamecaller|-8U2q&993{&972g&923[%9(2Z%8J3I%9:3E%9I4$%904&$8J39$8S3[$9I2h$8^3c$8m3c$8T3/$8J3e$953Q$8u2`$8@3J$8Z3R$9=3($8H3-$8m2i$8w3Y$9$3c$
Firemane Scalebane|-9S35&:$5Y&9M3:$9;2k$8C3E$8o2X$9E3y$9l5h$9$2h$9>3P$9n5U$8J3($9/3z$8^2q$
Firemane Scout|-:54M':65@':14h&9$47$:'4U$:%5L$9i4Y$:B5@$9y5^$:)4&$8U4P$9c2d$9n4i$:.5P$
Fizzle Darkstorm|FH{2+$
Flagglemurk the Cruel|JUk?P$
Flatland Cougar|(@x;H%B*;[%@);1%Al<&%B4<y%B;;t%A#>K%B)<,%B-<U%?V;K%AS<k$AK>H$Au>0$B-=_$AY='$B-<6$AR=U$Au<I$Ap>9$BT>i$Am<t$A';T$B;<5$>c;M$BH<J$B%=0$A_;Z$B#;h$AG<c$B_=<$B;;`$@_=F$A?=N$B$;w$AA<Y$@}=B$C9>t$A;;k$AZ>W$At;^$@H;,$A:>%$Al;n$AW>j$Ac<c$AQ<J$A2>.$BP<5$Bh=+$?I;+$B4=3$@e;X$BV<k$Ae>-$AT>L$Af<S$@b>c$@R;/$B><i$AS;c$
Flatland Prowler|(D4=='CH;[&Ct;M&D^=D&DX<1&CD:h&Cz=M&C[;Z%Dq<(%Cq;u%C'=(%CQ;h%C:<4%Co=Y%DJ<c%DE=9%CZ;{%D#;P$D+<l$CU</$Bw<n$C{<S$C8<g$C3;U$D_>#$DM<q$Dt=>$E%=X$BN=8$C@;p$Cf;z$D1>^$D%<6$Dg<[$By;)$D+;q$Cs?+$D3<%$Cx;f$C<<t$DU<B$C@;M$CG<,$B{<@$C:<%$D6>9$C{>>$@':[$DQ=?$D&=($DV=%$D9<l$Bp;K$CS<G$Do>0$BG;e$BE;V$D^=W$Dt<s$CC=T$
Fledgling Chillwind|(Y*4&$YU5?$Y:35$Xg6;$Yr4%$Ya2C$Z'4K$Xd3p$YT2c$Xi5W$Xa3=$X77.$Y#3E$Xq4;$
Fledgling Chimaera|(H*B_$H*Bp$H8BF$
Fledgling Pterrordax|(1G7B%2n74%2i7&%2_7-$2b7=$4$8'$4)8@$3?84$1B74$1H7-$2h7D$319N$1B7$$1970$
Fleeting Plainstrider|(DC5m&EL5,%DG6h%E281%DN7d%G)4z%G)73%E-4k%D83&%Dx3'%D{7F%Dk7d%D<5c$EX57$EB4m$GE8$$Ff5*$F;8S$GW7Q$F+7{$G37-$DM8Q$G77>$DB8Y$G&5/$EH3/$F;8f$D{8Q$H96O$Fk3t$E85'$E.30$E}7t$Fi3f$G+7}$Cz7R$Dh9#$Ez5)$D,5j$Fa4-$ET4f$G&6;$Fy7[$Ee5/$Ek5%$E?3&$Cl7d$Gj7P$G?7V$Dk89$Dj7=$ED7i$Db7}$D{8n$Et4z$Fw7u$E?8/$Dz4^$DP64$E%7h$
Fobeed|F4v2p$
Foreman Rigger|HIy=y$
Foreman Silixiz|FIx5_$
Foreman Tionn|F;p1[$
Forest Ooze|UO2/L$Rp*A$Np.;$S)*d$Rp*v$N{._$No/+$SB*C$S8)Y$TL)u$Rp)w$S@)+$S7+-$Rb*P$
Foreststrider|(Zc=-%Y^=2%UN>5%UG>m$Zx<S$Yr<c$Z7<y$Ta?5$UM?%$Z%=8$Ze<R$Ys=>$Tr?*$ZT<w$ZV=:$Tc>v$UJ?0$UZ>J$Z?=8$Yk<T$ZF=*$Yp=0$U5?<$Z_=R$TW>i$Z#<n$Z4=?$Zz=,$ZI<z$Zq=G$U&?8$Y}=)$Z$=H$Z4=)$Z@=Z$Z7=T$ZX<F$TG?B$ZF<<$Z0<n$Zk=9$UF>N$Zx<>$ZE=B$Z$=Z$
Foreststrider Fledgling|(SB?q%Zy>2%[>=r%V-?3%V'>U%Y{>}$Vl?8$WB>8$X0?,$Yn>L$Y:>G$Zj=t$V9?:$Z'>($Xq=q$Yo>n$[F=V$Uo>2$UN>N$W)>x$Y'>+$Z}=[$Y5=M$Xm>2$Xn>c$[I=m$ZS>3$WT><$UI>@$Yq?&$XN>S$W:>,$[<>-$Un>E$Vj>{$Z#>T$Z&?3$Zc>5$U^?+$V'?&$[0>($Xt=T$VG?8$U^>,$Y`?.$Ub>M$U{><$V_?)$X_><$XZ=U$Z;>1$Y'>_$[C=8$Z&>E$Uf>>$Xt>%$Z4=t$Ur?.$Y9>r$Vz?2$
Forsaken Assassin|FKa6O&K[6=&K`6$%Kr6N$
Forsaken Dark Stalker|FKU6F'Kj6>%KL62$Km61$L#6N$Ks6K$
Forsaken Herbalist|FQ@=d%QK=B%QS=_$Q0=f$Q,=s$Q?=N$
Forsaken Infiltrator|FKb62%KU6%%Kw6N%Ki6($KO60$KM6F$K_6G$
Forsaken Intruder|FKx6P%KN69$KY67$
Forsaken Seeker|FQI=K(Q5=X&Q-=n%Q>=I$Q0=y$
Forsaken Thug|FQL=K&Q9=S&
Foulweald Den Watcher|FM6:Y%M(9t%
Foulweald Pathfinder|FM-:#$L}9v$M,:O$
Foulweald Shaman|FM9:^%M$9u%
Foulweald Totemic|FLw9f&Lu:+%M.:R%Lf9{%Lc9^$M*:e$Lk9E$
Foulweald Ursa|FM9:W%M$:$$M)9q$
Foulweald Warrior|FLr9v&M#9^%Ln:,%Lc9R%M(:Z%M3:F%M/:($M3:f$
Frayfeather Hippogryph|(7XBK&7fBU&7LBM$7GBA$7CB6$7WB4$7:BR$7XB>$7QB#$
Frayfeather Patriarch|(6?BW$5zB5$6=BM$6:Bp$5{A{$6KBq$5sBM$5qB_$
Frayfeather Skystormer|(6XBI%6DBe%6LBP%6/BR%6/BC%6>BY$6SBh$6xBP$6@BD$6ZBu$62Bl$6_BW$7?Bm$6sBi$6+B`$6%BG$6'B-$6)An$5}BW$
Frayfeather Stagwing|(7GBD%6oBq$6oBa$76BM$7,BE$6zBr$6kBL$6#B&$6EBN$6fBj$6QBm$7&BN$7.BV$74Bn$77B`$7)Be$7.B5$7?BW$
Freewind Brave|F7)7&)7-73'6e7A%7$6z$6P6z$6}7I$706k$7=6v$
Frenzied Pterrordax|(2e='%2e=7%1==@%2(=-%3(;h$1Q<Z$2z;P$3I<Q$0%<'$0W<7$2F<Y$1z;L$04;b$2y<&$0V;_$0w;q$25;>$3-<9$1v;3$2j;S$3@<H$2B;O$1C=$$1K==$2F<7$2D;k$2N<.$1F=4$0y;?$2F;=$1c<_$2U<l$2U;`$3A;'$3U;O$14;_$2V;<$1'<e$1O=($3X;_$0(;b$0n<1$2x;.$39;i$44;E$2f=D$2V<&$2g;)$2p<c$05;A$2><O$2l<q$1><q$2);B$2q==$2};[$
Frostmaul Giant|=UD0I%UI18$U.07$Ub1B$Ub0i$UF1*$UI/o$V#0q$Uo0.$UI0=$UN0.$UP1D$
Frostmaul Preserver|=UM0C%U`0v%US0Y$Ue06$U'0/$U{1%$Tx0X$U?0}$U'0=$UX0c$Ua1@$U8/s$
Frostsaber|(^z2'%_*1[$_#1e$^c1[$^83($^[2+$_-2%$^d2$$_&1t$^?2:$[r2q$^r1Y$^K1s$^e23$_31d$^J2,$^(2t$^c2E$[g2k$^O2D$
Frostsaber Companion|(eSET%egE6%ecDf$
Frostsaber Cub|(_637%^i2V%^L2y%^637%_U3*%_l3)%^k1p%_b3>%_72`%_O2Z%_>2)%
Frostsaber Huntress|(_c3#%^n2J%^p2k%_h3;$_32N$^X2p$_.2X$_L2P$^Q2v$_E2`$_;2E$_=2U$_`30$_p2v$^Z2a$^u31$_<3/$_/3=$_$3<$_:2$$_a2f$^d30$
Frostsaber Pride Watcher|(_U2q$_+30$_h2q$_T2_$_M3B$
Frostsaber Stalker|(^E3%%^a3$%^M1_%^V32%^C3@$^c3A$^m3($^02z$_-24$^m1d$_-2D$_>25$^{2n$^L37$^Z2<$^c2i$^o2a$^r3A$^o1t$_#2>$^Q1m$^c2V$^k2O$^R24$^H2q$^[2L$^)3'$^R1}$^k39$[y2{$^02g$^Z1f$_22<$^t2x$[q2b$^c1p$^92r$^v24$
Furious Stone Spirit|7H%Bh$
Fury Shelda|JfhCk$
GONG BOY DND DNR|U/LBW%
Gadgetzan Sniper|F213&$
Galak Centaur|F@H:i$?F:?$?z:a$
Galak Flame Guard|F8W7O%
Galak Marauder|F8Z7D(9E:A&8Q7S&8A7;&8O79&919w%9;:K$9W:Q$8@7H$
Galak Mauler|F8L7F)8L75(8_7B&9D:_%9F:H$9`:Y$9G:1$8S7S$8E7P$9J:Q$
Galak Messenger|F7x8*$
Galak Outrunner|F?E:>$?z:`$@G:i$
Galak Packhound|(8.9v,
Galak Scout|F897[(8-7A&7Z7'&8C7f%7u7'%7i6n%8;7k$7j6U$7r7>$827o$
Galak Stormer|F9M:J&9;:H%8X7L%8_7B%8I7M%939q%8G7>$9F:9$8<78$9D:R$8Q76$
Galak Windchaser|F7n70(8)7K(8674'7{7W%7n7X%897G$8M7i$7h6_$8*7r$8:7_$8'75$7m6w$7q7M$7_6e$7r6f$
Galak Wrangler|F8.7c)7r6q&7v73&7i7#%8(7V$8)7s$8R7r$7p7.$7z7=$7q7G$7Y6b$7m6`$8-7L$
Gamon|FK11D$
Garn Mathers|F=o1b$
Gatekeeper Rageroar|JRX/2$
Gavis Greyshield|F;)/p$
Gazz'uz|FJa0Z$
Gelkis Earthcaller|F?zE+%@BE%$@tEG$?WDx$@9EA$?^E2$?lE+$@tE8$?uDs$@jEC$@ADj$@,E6$?VE)$
Gelkis Marauder|F?jDv$?`E&$@&EU$?`Do$?wEL$?lE'$
Gelkis Mauler|F?bDr'?^E($?zDr$@*ED$
Gelkis Outrunner|F@PEM%@=EO$@0Do$@cDw$@XEX$@YE8$
Gelkis Rumbler|7?yE+%@=Dj$@tE9$@jEB$?XDy$?VE)$@.E6$?lE+$?tDt$?ZE2$@:EA$@AE%$@tEF$
Gelkis Scout|F@rEY&@^ER%@hE&$@2Dx$@VE&$
Gelkis Stamper|F@kEO%@7EU%@zE8$?}EQ$@#EF$?RE0$?nDo$@HDo$@yEG$@OE<$?aDw$@NE&$@kE0$?gE.$@3E&$@ZE.$?oE*$?xDn$@(E,$@aE[$
Gelkis Windchaser|F@-EP&@XDq&?[E(%@fEH%A$E?%?kE#%@nE8%?zE)$@@Do$@QE2$@WE=$@PEZ$?rDp$@yEQ$@3E=$@DEB$?QE,$
Geltharis|2O16'$
General Colbatann|/X(1w$
General Fangferror|JPO.e$
General Twinbraid|F:w7<$
Geolord Mottle|JGd1w$
Geopriest Gukk'rok|JA+9$$
Gerenzo Wrenchwhistle|FK)>:$
Gesharahan|WCQ8'$
Ghost Howl|,DB>C$
Ghost Walker Brave|FC8CH$C6C<$C-Bx$C%Br$BiBl$BuBs$
Ghostly Marauder|ABGFG&B:FE$BRFF$BRF)$BJF/$
Ghostly Raider|ABIFN%BMF=$BTF.$BCFE$
Ghostpaw Alpha|(L:8*&L67b%Mi6i%O)8n$No8M$Mf6)$MR6D$NF8;$L/7u$MK7&$O892$Lk7V$Ma6X$Ni8t$P(9I$Li7=$La7C$Md7%$LF7M$Me6?$L^7X$
Ghostpaw Howler|(K}8v&LA91&K<9H&L<9C%L+9P%K{9t%L39p%L*:'%LG99$Kb9Q$KE9j$Kf9*$KV9D$Kg9C$LQ94$L/8Z$L^9D$Kv9>$L/9`$KV9l$KQ9S$K_9Z$Kx9U$
Ghostpaw Runner|(JH7o%NW?(%JK8D%N/=l%N8?u%P[>}%Nn@)$Nc?7$Mu>_$Os?s$Nk@9$Mh>3$MW=t$M3=>$Ms>i$Ne?v$PN?7$P3?)$QN>X$M;=D$Pk?`$J:8*$LN6C$N(>[$K?8S$Ma?%$NY?l$Pw>G$MZ?c$Op>v$N:=Q$QM?Y$Mo>>$JR7z$N&>O$JF7}$M4?8$MH='$NB=a$NI?Q$PR?S$PB>@$R<={$Pj>6$R3>M$N9=e$N$>F$QZ=w$QD>T$K66l$MH?_$NH>l$Mr?_$QK@-$R(>V$Om@-$Jr6}$Qh>D$Mj=s$M$?-$
Giant Ashenvale Bear|(Nb49$NO57$N^5<$
Giant Darkfang Spider|(;{3a%<+4#$;C2q$:@3R$:,2q$:h3$$;12p$<.3n$;Q2u$:b33$:J3T$9}32$;v3H$:-3%$;`3.$;q3k$:+3I$:.39$;i3L$:W3L$<93r$:e3F$:X3<$
Giant Foreststrider|(RO?P&Rg>l&S,?_%Rm>$%Rn?U%^a:q%S'?0%S+>M%R`?M$T-?9$S*>l$S%?A$S:>Y$RV>{$^H:r$RH?-$R_?B$R@?I$Ss?9$T.>k$RJ>{$T5?+$T8>>$S{?n$S/??$Rp=k$RV>m$S}><$S9?K$^Z;;$_*:r$Rf?3$S{>e$T3?H$Sm?K$T)?K$Sz?_$T5>M$_&:b$^R;E$Rq?)$SH?x$T:?a$^H;M$^A:y$S:?r$T%?#$Sp>a$^u;%$Rp?;$R@?8$
Giant Webwood Spider|(gTB$%gMB6$gIAx$g=C2$g3Bv$gaAw$g@B0$gIC@$g@Bq$g`C%$gaC2$
Gibblesnik|J7&5l$
Giggler|,E@B3$
Githyiss the Vile|(gW@[$
Gizelton Caravan Kodo|(BTB>%BKB3$
Glacier|(_I3$$
Glasshide Basilisk|(0i3{%2j4I%154;%1Q4b%1R6I$1e4m$0i2h$1f3A$1h3Q$3062$2;4`$0h3S$0h4l$1c6D$2<4A$1B24$1}1L$1e5{$0y4>$1)3@$1158$1w4_$1X4H$2N56$0i3h$1B4s$0Y3B$1R3c$0j4{$1#5E$123L$1Q62$2<0V$0j2y$1+4^$1N5B$2_3.$2`5I$2q2z$0X5F$1s4{$2`2$$0z2z$1T6Z$0g30$3:0t$0V3Z$2'3r$2C2'$1u6*$2+5{$2r6[$0S57$0W33$2z5H$112E$123q$2L6W$0}40$0{4r$
Glasshide Gazer|(..6N%.s6C$-h3P$062E$-w4:$/n25$/Z2G$-e5G$/34<$-25F$0T5k$.P19$-V5k$/v5X$/n57$/K58$/[3;$./18$/^3P$/L24$0O57$.s6S$0)3I$.R1'$.s2i$/*2i$.?3A$/n4q$.P28$.a1w$.b1C$0A3/$.@1m$-k1m$.M2i$020j$..5($.-23$.`6U$-v5z$0$1($0H5F$0i5X$136T$-461$.R4a$-C5k$-x5&$/'1E$/*1m$.c3y$.b2C$/+2?$0U5[$0856$-d5V$/[1m$.Q31$/h5H$./3A$
Glasshide Petrifier|(..7w%.c7Y%,'4p$.=7R$+p5%$,n6P$.i8A$+`5Y$,X7N$-46x$,&4)$,760$,Y6B$,}6D$.68H$.G7r$.P8D$,H4=$+p7N$+^3b$.(8A$-i89$-x8:$.D6f$.Q7b$,Y4M$,'7>$-y8'$.?8:$,77b$.e7@$,b3t$,'7O$+p6h$+q6T$,Y6f$,+3s$,G7>$.N7N$+`4+$,H7O$,'62$-56E$,H62$+K6T$,87?$,Z6u$,l6g$+M6f$+[7,$,l4H$,%6C$
Glibb|(/hA/$
Glutinous Ooze|U1$;_%2`<2%0r<K%0G;`$2M<u$1Y;P$4);J$2h;<$/p;S$3'<R$0L;k$0t;m$0#<8$2e;^$2};r$0G;J$2p;G$2=;4$0&;P$3A;P$2D<l$1C;N$37;I$3U;u$0A<:$3/<$$1e:}$3);T$1);1$2%;*$2<;B$15;;$2?<)$2W;K$1><P$14<%$09;v$2*;W$3:<3$1B<8$
Gnarl Leafbrother|;88?i$
Gnarled Thistleshrub|7--7V%-27r$-:79$-T7N$,`7q$-S7z$-_7Y$
Gnarlpine Ambusher|FdzB-)e-B1&dyAp&dqB8%e%B8$
Gnarlpine Augur|Fc+Bo)dPB4(d4BB'dKBA&bp@_&dZB4%d*BE$bYAy$
Gnarlpine Avenger|FbKC#(bNBo%bMC6%bbBp$bPBT$
Gnarlpine Defender|FdYBH+d;BJ+c_C:)dHBV&dQB6&d)AY&bYAo&dOBN%cdAa%d2BH$d0BT$ceCG$cfC/$ddBB$bf@b$bm@j$bZB$$dLBB$bXB5$br@r$bcAe$c3Bn$
Gnarlpine Gardener|Fc{??&dL?C%cl?E$d=?;$d<?*$dH?,$da?1$cx?L$dj?*$d3?D$
Gnarlpine Mystic|Fe*>u)e$>h%dj>g$
Gnarlpine Pathfinder|FbIBe)bCC;'bEC&%bUC6$bYBo$
Gnarlpine Shaman|FdOB>,dBBK*b^Az(dUBG&d5BK&c`Aa&bm@W&cfCA&d8BW%dAB;%bUAh%d)AT%bTAx$b`@^$b`B-$
Gnarlpine Totemic|FbJC2&b?C>%
Gnarlpine Ursa|Fcy?C&dU?G%cz?3%d>?3$dP>q$dN>{$
Gnarlpine Warrior|FdK?8)d2AS'cfAW'cu??'dW?6&e&>x&e'>_&dC?#%dZ?*$dC?/$e&>l$cTAZ$dv>f$
Gnome Drag Car|P4e3&$
Gnome Racer|P4q3($
Goblin Drag Car|P4w2e$
Goblin Racer|P4n2k$
Gogger Geomancer|FFD>j)F<>u(FK?#&F6>b&F5?(&FI?+%FP?:%
Gogger Rock Keeper|FF4>U(FG>q(FN?)&FD?-%F9>v%F9>g$FE>b$
Gogger Stonepounder|FF>>{*F0?+%F:>h$FL?-$FO?9$
Goma|FK11B$
Goodie|(N'?f$
Gor'marok the Ravager|F.:57$
Gordok Enforcer|F<$@[&:.B2%:bAY$:ZAc$9_AY$9rB+$9jBa$9yA$$:+A:$:#At$:{@p$:0AF$9nA#$9qAI$:6A}$;*Af$:$@Y$9nAn$;'@b$:-Ag$;&A6$
Gordok Hyena|(;hAA%:,A@$:oA6$;BA.$9{BJ$:0B)$;'@u$:&Ai$9l@l$;sAA$9rA3$;PA.$
Gordok Mauler|F<AA<&;Z@z$;DAE$;oA=$;RA:$;YAE$;'A%$;wAH$;u@i$<+A8$<6@{$;'Ah$;A@q$;(@d$;&@S$<B@}$<=@k$
Gordok Ogre-Mage|F:%A/&9sBT&9zAE%9oBA%<0AE%;+@p%<2A5%;'@O%;k@s%9gA{%9sBo$;(AG$9jBj$;AA$$:iA;$;y@r$9zB4$;LA+$9FAn$:+B:$9gAS$9WAi$;fA?$<,@n$9jA+$:)BH$:1A_$:ZA:$:VAm$<;A*$:NAc$:UAC$;H@i$;{A=$<*@x$9xAq$;)A1$;X@m$:aA1$:6AS$:0Ar$:;An$9nAd$;R@w$;VA5$9k@r$9w@b$;(AU$<4@w$9j@h$
Gordunni Battlemaster|F6SA[%6jAc%68As%6gAC$6fA3$68B+$61Ah$6CAi$6sAG$6yA`$6aAs$6cA%$6mAO$
Gordunni Brute|F8XA;'8:AN&<0>c%;A>P%77Ar%;G>?%;v>U%88Ab%;6=W%<?>V%8.AQ$<M>Z$;Q>[$;<=d$;5>/$;A=w$8FA@$;t>c$8YAQ$7GAf$
Gordunni Mage-Lord|F6lA`%6KAx$6SB'$6nA.$6nAu$6^A&$6.A3$6AAx$6[AK$6wAS$6MAQ$6.Am$6gAI$6JA@$
Gordunni Mauler|F80AH&8NAB%8XA9%77Al$8WAK$7PAZ$8AA`$7>Af$
Gordunni Ogre|F<D>_';5>U%;5=g%;M>W%<O>`$<:>f$;@>U$;r>?$;0=L$<(>d$;s>X$
Gordunni Ogre Mage|F;0=W%;C>S%;B=m$;3>I$<&>X$;q>F$;w>a$;K>E$
Gordunni Shaman|F7'AW&6g@o%7+AK$6pAG$6VAl$61A3$7+Ac$6bA-$7:AP$6tAu$65AL$7KAX$
Gordunni Warlock|F7=Ab$6GAi$8LA8$85AM$8<Ac$8BAE$8QAK$7%Av$6.A{$6;B#$7QA^$6FAL$7AAl$6;AA$6YAg$
Gordunni Warlord|F6aAA%6uA7%60AC%6lA%%7#AI%6BB$$6e@n$6AAk$6<AK$73AX$6FAG$
Goreclaw the Ravenous|(:56H$
Gorehoof the Black|FFt<M$
Gorgannon|2KG4,$
Gorina|FL:0Y$
Gorishi Egg|U/h:=$
Gorishi Reaver|(/^:>'/Y:R&/X9^&/v:x%0<:m$0+:&$/L:V$/Z:/$0.:9$/r:9$/v:($/`:t$0J:$$0G:Q$/v:J$/f9t$/f;%$/R9t$/m:V$/f:i$0&:t$0O:e$03:f$00:[$
Gorishi Stinger|U/t:r$/M:O$/i:f$/J:E$/[:a$/{:6$
Gorishi Tunneler|U/o:t%/b:i$/g:W$/W:H$/J:W$/S:U$/m:H$/A:a$
Gorishi Wasp|U/W9}%0;:+$/p:H$0@9p$/n:Y$08:8$/j9g$0A:Z$0=:J$/m:>$05:y$069q$
Gorishi Worker|U/x:j&/[:U%02:G%0):m$0:9f$/f:%$0D:-$/P:M$/s:#$0%9k$059w$00:/$/Y:i$0N:-$05:S$/e:k$/y:D$/[9l$
Grand Foreman Puzik Gallywix|GJ%5a$
Grandmaster's Training Dummy|PdqDH%BF=_%dcDG%L[0o%L807%
Gravelsnout Forager|F7I87$6x8t$8l9/$7B9_$6B5F$
Gravelsnout Kobold|F7:8j$9E9i$6z8J$7w9?$6v7x$8s9Z$6a8%$8*:#$
Gravelsnout Surveyor|F7-4M$:$;0$9A;=$7@4g$674?$
Gravelsnout Vermin|F6>7$$8U8T$6^7{$9%8K$
Gray Riding Kodo|(@&<n$
Great Brown Kodo|(@%<q$
Great Courser|(M`A_$N9Ai$MrAa$M<B3$
Great Gray Kodo|(@&<s$
Great Wavethrasher|(Ly)c%M6*l%MH*z$L@+G$M2)E$LS-,$N&)4$Nl+5$MA+r$LP-I$Li):$LS,A$MS)=$O*,w$N`*d$LZ,'$L>+S$NL*d$La.&$M=)5$Nk,[$Lq)0$L[)N$Lb+w$M[)'$LJ+[$LL+L$NJ)L$
Great White Kodo|(@%<s$
Greater Barrens Kodo|(;d8f&>@7p$
Greater Firebird|,1-3a$
Greater Plainstrider|(EZ5u&Gb6c&E86*&FX7H&Dq6-&F.6:%H.6k%Ei6k%F?7H%HF6s%E36x%H?7_%Fe7;%HH7i%FY5t%FM7A$Gp6c$EO7K$F$7K$GP6g$FI5M$Ff65$EC76$GB6k$E;70$G56I$Fv67$HJ7,$FW5b$Da6x$Ek7b$Fq5r$Ea69$E67?$E}63$El6T$F_6S$FN5B$Eu6<$EW7T$FI77$D^65$Ed6^$Fx6V$Es7W$Fp6^$HK7L$Dj6d$F;5K$Fv6C$EI7?$F37N$H27W$G?6Q$Fn6,$EH6#$F37b$Dw5e$FT63$G(6G$
Greater Thunderhawk|(<V8W%;}8n%;t7}$;P8B$<^7h$<@8m$<y7t$<K7J$<v8P$<L7x$<+8T$<m7r$<a8r$<K7>$
Greela "The Grunt" Crankchain|FLY0Q$
Greenpaw|Fd+BD$
Grell|2eb@e.f0@f$ee?w$
Grellkin|2fB@z/er@v.fA?s$fI@f$fi?w$fd@2$fZ?j$f/?S$fp@F$fd@[$
Gretheer|,1wA>$
Greymist Coastrunner|FZW?3*Wr?W(Zk>r'VO?L'Z;>R'ZM?7$[M?0$Zp>e$
Greymist Hunter|FT1@9'Ta?S'
Greymist Netter|FUE?^&[_>1%
Greymist Oracle|FSW@V'S?@R'^Z<)%^f<1%Si@M%
Greymist Raider|FWu?Z$
Greymist Seer|FZi>w*ZO?/(UB?`'Z<>T&VP?L%ZX?7$Zt>u$
Greymist Tidehunter|F^_<,)Sn@L(S>@Q&SU@Q%
Greymist Warrior|F[[>0(Tb?Q'T*@2$T8@=$
Grimmaw|JbKBa$
Grimtotem Bandit|F8S8,%8<8$%8)8X$8#8Q$8y8W$
Grimtotem Breaker|F?;4o&?$4R&?14f%?W5+%?K4w%?I5*$?d4z$?Y4u$
Grimtotem Brute|FFq<C*Fl=:'Fh<_&Fm<}&Fk<1%Fl<H$G)<e$G)<X$F};I$FM;h$
Grimtotem Destroyer|F;u47&<64E&<:41%<+4-$;e4:$<'4<$
Grimtotem Earthbinder|F<.4@';{4?$<#40$
Grimtotem Elder|F?V4v&?Q5/$?C4v$?a5,$
Grimtotem Geomancer|F8+8L'8u8Z%8_8@%838V$8%8T$8W8*$8f8f$8@7{$9$8$$8w7x$
Grimtotem Mercenary|FFl;k+FO<$(Fb;s'FL;j'G%;J'Fa;a&Fv;f$Eu<#$FX<2$Fo;W$F%<,$
Grimtotem Naturalist|F:b?`':d@=':L?l&:`?p&:Y@4%9Q@E%9`@9%9X?p$
Grimtotem Raider|F9^@>(:b@:':Z?e&9a@.&9V@5$9T@F$9J@@$9N?o$:S?s$:k?q$9Y?t$:H?n$:m?[$
Grimtotem Reaver|F7x8Q&8+8G%8,8_%7i7p$9'8'$
Grimtotem Ruffian|FFu;X'Fe;t&FQ;}%F^;h%Fn;t$Fy;L$Fl;W$Fn;e$FG<C$FG<[$
Grimtotem Shaman|F9d@:%:S?n%:Q?[$:a@=$9O@I$9d@#$9T?p$
Grimtotem Sorcerer|FFu<r)Fr<9&Fk<d%Fg</$Fn<C$Ft<K$G-<_$Fn;p$FT;}$
Grimtotem Spirit-Shifter|F?T5&%?`5+%?34k$?I5#$?>4s$
Grimtotem Stomper|F8,8N&8Z8D&8{8Z%8=7}%858M$8T8*$8<8Z$9#7y$7{8C$7q7t$8Q8d$
Gritjaw Basilisk|(Dk@g&E*@y%DnB'%F{Bd%EOA-%E_B.%Di@/$DRCp$EuD?$F?Bg$E-AT$D_A#$EPA[$DVCA$EA@i$DuE*$FwBW$ELAK$FbB8$D2AZ$E;AH$G7CQ$Dy@/$D`B)$EUCe$E<A[$G'C8$EmAC$F3Am$E0B=$EwB-$DLAv$D3Ah$E0@j$Dq@W$F5A1$E?@O$D_?v$EkB5$E1D6$E?DN$EY@o$FKB-$D@CQ$DfA4$DEBW$E#Cc$DDAK$Dh?a$D}@=$EnA7$D_@-$F7AX$FTBz$F'C3$Eq@v$FsCC$E/A*$F*AX$G)BW$
Grizzle Snowpaw|JYz/W$
Grizzled Ironfur Bear|(7f?`&8+?a%7}?w%9IBs%7L?Z%7r?;$9RCU$9NC0$97BW$9HCE$9HB+$9)AP$7d?H$7m@&$82>y$7R?E$9^C;$9UBy$9NB5$9`C)$9.Ay$9*A@$9'A[$9;BB$94B0$7E?O$
Grizzled Thistle Bear|(T*>m%T$??%TI?>$T,>c$UP?*$Sy>B$T<?A$T<>s$Ti>p$T$>y$T5?1$T2>x$T+=z$Sy?1$Td?($UC?7$T+?&$
Groddoc Ape|(8.Aw&7AA:%7pA_%7mB*%7hAK%8MA{%81B&$8w?z$8YB6$8fB-$7pAm$9%>b$8[B+$7cAC$7aAo$8d>z$8TB@$8:B0$7rB=$
Groddoc Thunderer|(>9E#%=SE;%<&CN%;2Cm%;tD<%<rDm$<xE4$>4DX$;MCI$<OD7$=-Df$>XE-$;MCY$=bE=$;WCQ$<gDv$<YE@$>bDm$;pCR$<eE4$<GDp$<OE#$<XD;$<_Di$<dF$$<sDH$=3DS$=*EI$=@EU$
Ground Pounder|7244p$2P2R$
Grubthor|,09@k$
Gruff|*0;;O$
Gruk|FD}5O$
Grundig Darkcloud|FFn<}$
Grunt Bek'rah|FK61}$
Grunt Komak|FJz1Q$
Grunt Kor'ja|FG#0J$
Grunt Korf|FK32$$
Grunt Mojka|FK'1S$
Guard Edward|F<115$
Guard Jarad|F</10$
Guard Kurall|FF_6@$
Guard Lana|F</10$
Guard Narrisha|F<015$
Guard Tark|F<010$
Guard Taruc|FE#5O$
Guard Wachabe|F7(7*$
Gusting Vortex|7.71b$-J6=$0:5l$/e4x$/l4I$
Haarka the Ravenous|,,32v$
Hagg Taurenbane|H;.9$$
Haldarr Felsworn|2Oo1g%OR1w$Oo1u$
Haldarr Satyr|2Op1d&Ob1r%OU1f$Og1_$
Haldarr Trickster|2Og1s$OT1o$Ow1`$Oc1h$
Harb Foulmountain|J9$8b$
Harroc|FH30+$
Hatecrest Myrmidon|F7GHG%7THW%7CHa$7?Hp$7GH2$7@H)$7YG{$76H5$7QH=$
Hatecrest Screamer|F8cH(&8RG^%8nGl%8xGv$8^GK$9.Gm$8RFy$8eGa$8=G=$8CFr$93HH$9#Gc$8oH#$8jHE$9/H3$8^HK$8ZGk$8JHB$
Hatecrest Serpent Guard|F6hH2*6jH&(6TH$'6sH;%6QGm%67HQ%6@H@%6gH<$6LGz$7'HC$6nGq$7OHH$
Hatecrest Siren|F8FG'%8lFv$88Gk$8:G7$8@GO$8XGz$8PHK$
Hatecrest Sorceress|F6eH#)7*HJ&6[H.%6NGr%6<HH%6qGt%6^Gt$6jH-$6zHT$7PH*$6zHA$73H[$7XHA$7QHL$62HR$7>HG$7IHR$7UHg$
Hatecrest Warrior|F8iGX%8cH<%9#Gi$8RH:$9,Gh$8^H1$8ZGb$9$Fn$96Fs$89H$$8vH2$86GW$9;HH$8:Fx$
Hatecrest Wave Rider|F8SH$%8WFm$8AH3$8DG`$8nH4$
Hatefury Betrayer|2Fl@L$FS?r$FC@d$EX@&$F$?r$F#@4$F<?e$Ey@Z$EW@H$FQ@w$FU@W$FS@k$F4@j$F;@,$Et@,$Ec@@$
Hatefury Felsworn|2F.@I%F*@r$FC@6$EA@>$Ee@P$FG?e$E{@j$F)@`$EG@H$FM@,$FX@#$F_@O$EP@N$Fv@X$F;@>$
Hatefury Hellcaller|2FI@K%F?@d%En@#%Ej@Q%EY@5$Fh@I$Ex@O$FD?o$Fs@G$Ei@0$F,@>$Fb@S$F:?w$F1@j$
Hatefury Rogue|2FB@j$Ej@F$E}@&$Fp@a$Fo@P$F2@Z$F4?l$Et@N$FC@W$FQ@6$G%@Z$FD@y$Es@?$EZ@Y$
Hatefury Shadowstalker|2FI?s%Ei@9%EQ@@%FK@>$E}@F$FLA($F:@3$Eb@,$E}?s$F`@f$EH@6$
Hatefury Trickster|2Eg@[%EO@.$F;@r$Ec?w$F3@%$Et@a$E8@6$FB@&$F4@7$F)@/$F)?x$Es?w$Fh@X$FK?v$
Hayoc|,:N3K$
Hazzali Sandreaver|(,e25&-#27%,Z2r$,52?$,h2K$,X2*$,h2Z$,k1}$,r2J$,B2E$,^2T$,}2E$,%2y$,92S$,D2k$
Hazzali Stinger|U,Y2-%-73($,{3D$-*2q$-L23$,D2l$,/3=$-.1i$-W2i$,/3Y$-a2_$-,2a$-52V$-M2M$,t36$,}1l$-83>$,&3B$
Hazzali Swarmer|U,T2+&-=20%+q30$,D3H$+[3*$+x37$,d2,$,'3.$-,1s$,l30$+x2-$,{2{$-:2p$+g3I$,H2z$,e37$,t2C$,T3J$,e3%$-Y2+$,s3'$+q3Q$,/2,$+q26$+y2e$-U2_$+j39$-.30$-32i$-L2a$,83P$,U39$-.2F$-Z27$,[2P$-*3:$
Hazzali Tunneler|U-%2:%,=2^%,`2o%,q29$,P25$,129$,?29$,O2E$,}39$+`2K$,22Z$,t2D$,/2o$+s2Z$,&2Q$,92z$
Hazzali Wasp|U,E23&-D2A%,C31%+z2A%,/3H$,%23$,W3E$,;3@$-13I$-324$-;2_$,y31$+x3Z$-32$$,=3%$-+2-$-[2<$+x3J$-32y$-+2=$-)3)$,G3c$,J3P$-D2V$+p3A$-W2H$-91o$,*2=$-+2M$+i2[$,23&$-B2h$+_3A$,N3'$,42T$,'3R$,X3.$
Hazzali Worker|U,H2/&,j2;&,f1z%,H2p%,R2d$,.2?$,j2g$+g2K$,P2@$+h2Z$-Q21$,[2:$,/2w$,X21$+y2f$,z2Y$,G2V$
Heartrazor|*7j:_$
Hecklefang Hyena|(BJ5r'BY6b%Br89%D.8h%CG5q%Hb5b%Bz7W%GS8T%F}9=%C44p%C'8$%F>9V%EP4E$Br6g$Hz5u$Hn5i$EY9j$Hf5}$E_9B$Dq9X$CM8o$BQ5D$IM3d$C+3Z$B}8[$HC6L$C+8y$D#9($GY4E$G{4w$IH3P$B^6,$C&4z$B:5u$I05b$D<4)$C?7@$E/9>$C)75$C)4=$C78[$Cn9=$D-9'$GW4_$Dx9a$H-57$CH8S$C>5A$I65G$F&9N$HR5b$Ct4`$C%83$C@8{$HI6B$C/56$DI4j$C(3o$Gk4s$Hl5W$
Hecklefang Snarler|(@w8Y%B78S%Aq7j%@38}$@N8($?f6w$B-8y$A%8B$B%8&$BE8T$@X77$@?6y$BP8C$B>7j$@O7,$AZ8,$@H7y$B=8v$Ak88$BI9#$A[8B$B-7z$B<8l$@m8w$@'9,$
Hecklefang Stalker|(<c8T%;u7&%<S72%;t7?%<38K%<t7q$<D8A$;w8G$<?7-$<C8X$<P8C$<h8A$<W7W$;U7p$;g7}$<d8j$<k7R$<y7`$<;8C$;N7{$;J7l$;m7O$;E8*$<g7a$=+7h$;T7Q$<F8l$<{7i$<87r$;T8+$<k8b$;p8f$
Hederine Initiate|3SS0u%T$1q%T(2$$SM12$T90y$SI1t$T10*$SP0c$T,0:$Rn1K$TK1&$Sz1g$SC2S$SJ2H$Rx1>$
Hederine Manastalker|3Ra2Q'Rr1W%T,1s%SS1?$SA1b$S^0p$TB16$S{0/$S01[$SG0_$R{1H$S)1D$SB2?$S'1/$T.1^$Rs1=$
Hederine Slayer|3T^1)%S=2Q%T40r%S+1P$T%0j$SP0P$Rt2m$T&/}$Ru10$Ra2Z$S82B$T%1K$T.1g$SU0v$
Heroic Training Dummy|Sd_DE$L[0o$dvDE$BK=f$L807$
Hetaera|UQE,P$
Hexed Troll|FC<.3)C+.@%C8.P$Bi.>$Bz.H$C@.G$C'.6$By..$Bp.H$
Hezrul Bloodmark|FC483$
High Chief Winterfall|FYY/#$
High Cultist Herenn|F5E:J$
Highborne Apparition|AO.2,%O'2=%Nh2Z%Nc2=$Nt24$NZ2T$OC26$NY2F$
Highborne Lichling|AO623'No2<%O32>$Nd2V$N_2f$Nz2,$
Highperch Consort|(80;7$8:;;$80;D$7i:e$8W;<$
Highperch Patriarch|(8G;?$8G;P$
Highperch Soarer|(7g:S$87;=$
Highperch Wyvern|(8,;'%8@;X%8M;:$7j:Q$8Z;J$8+;<$7h:[$7p:n$7s;L$8C;C$7`:Q$8H;M$8;;L$7y;'$7{;F$
Hissperak|,CRC:$
Hive'Ashi Defender|U3l@L%3jA3%4JA1%3T@O$4.A<$4kA*$3X@p$4C@F$3S@c$3m@9$4B@v$3y@;$4iA@$4f@q$4O@R$3fA'$4UAB$4`A1$4cAK$3t@a$4S@o$
Hive'Ashi Sandstalker|(3n@2%4<@v%4R@U$4$@6$4iA5$3L@^$4NAD$3}@K$4`@k$4(AC$4-A)$4XA9$3Q@;$4@A&$
Hive'Ashi Stinger|U4%@X%2B@:%2e@I%3VA%$2T@Q$2Y?o$2=?^$2z?u$4g@}$3r@K$2q@)$2r@7$2_?Z$4H@s$3Z@V$2g@0$
Hive'Ashi Swarmer|U4'@n%20@(%4^AA%4,@P%4iA<%2&?s%2t?s%4o@f%3fA1$3f@?$3tA<$4.@C$2E?g$4N@p$2;?q$24@@$2=@F$2M@F$45A-$4VA3$21?w$23?h$2c?u$3N@w$49@M$2E@P$2K?`$2h?g$3gA#$3b@Z$4a@f$2h@>$3w@J$3j@1$3C@d$2X?h$3j@k$
Hive'Ashi Worker|U4$@A$4M@p$4d@a$4)@K$3W@l$3m@3$3j@P$4kA+$3l@`$4E@u$4VA5$
Hive'Regal Ambusher|(0W>f&0+>^%0T@F$/Z?)$0=@?$/'?w$/p?K$/.?%$.{?5$0l?1$/J?+$0G@%$/G@4$/g?q$.}?#$/p?^$0<?($/1?x$0,?3$/;?1$
Hive'Regal Burrower|U0p?;$0E?1$07@)$/=?4$.x?B$/??m$0[>e$/z?t$08>m$0r>i$0t?i$
Hive'Regal Hive Lord|(/(>v%/D>y%03?M$0E?-$04>q$/(?,$0V>a$0[?2$/n?o$.j?'$/3?i$07>[$/{?'$0;?R$0j>i$/.@-$/p?*$0r?C$/e?2$0d>`$/a@4$/i?@$0>?x$0G?=$0W?j$0i?Z$0o?x$0??g$/H@-$/T?/$
Hive'Regal Slavemaker|U/V?#%02>g$.p?&$0s?f$0L?w$/^@&$/3?n$0E?-$/.?-$/K?{$0c>u$01>U$/e@:$0W?;$.z?.$07?:$/>@#$0*?Q$0q?3$//@($/y?v$0O?/$/D@1$0R>y$0M?F$07@'$0,?h$0_?R$0F?Z$/T?C$0S?g$/=?q$09?&$/f?w$0C>a$0h?p$/1>y$/[?5$/$?Q$/%@+$0C?I$
Hive'Regal Spitfire|U0[?f%0O@.%/>?'%/_@%$/$?v$/d>z$0D?n$0*@3$/L@3$/,?:$0a>q$0k?8$0c?x$0&?I$0+>d$/w?p$0?@+$/%?C$0=?3$/a?J$0.@?$0>?D$0f>{$07?Y$0g@=$0Z?.$06>{$/9?z$0*>U$0L>^$/k?8$/v?6$.x?)$
Hive'Zora Hive Sister|U1DBo&1<At%1TBd%0kBh%1JBi$2EBF$1)B5$1KAe$1.Bs$1yC:$23Bk$1lB$$1zB;$2:Bb$1AC.$1:C5$2LC'$1DBU$1?B,$1LAt$1#Bt$1:BN$1/B,$10BC$
Hive'Zora Reaver|(1%B{%1>A_%1sBe%1MBz%1BC($1eB[$1CB[$1}C*$1[Bk$15B'$1RAw$1qB)$1uBs$2GBh$1GAm$1WBa$25B9$1$Be$1DBh$1#C3$0kBv$1MAc$1#B@$1KB1$1cBt$
Hive'Zora Tunneler|U1BA{$1'BN$1OBV$2/C)$0tBz$0jBy$1EAR$1dBu$12C>$
Hive'Zora Wasp|U1MC2-1LAS,0}BO+1cBR+1eC7*23C*)2.B-(0sB}(1NAJ'1SBI'1)Au'2OBM'1'CD'1.CP'13C@'1RB,'1PBr'1uBG&2KBc&1lC7%1jBY%1UAX%1cC?$
Hive'Zora Waywatcher|U1>Ae$2DC#$29Bo$1PBm$0pBs$0{Bj$1^BU$1DAl$1*B2$2AB;$1QB[$1NBw$1gB)$1xBV$1+Bw$1FA{$1TC($1_Br$1=BT$1vBf$0vC/$
Holgar Stormaxe|FJB1O$
Horde Deforester|FMU4u%Jg7>$M<5.$M35($K,6p$M-55$MB4x$K(7*$Lq4X$N$4D$MR5.$MK5&$MC4_$Ls4u$Jp7-$JY7E$
Horde Guard|F?o8K(G<3T'FG6T&E,6Z&E76O&?g8X%?y8A%EQ6p%Df4}%F^6A%Dt6K%C<6q%E06>%EM6D%Db4i%?g8B$?p83$?T8.$E&5&$@,8Q$G@3d$G-3P$?r8^$
Horde Laborer|FIG7v(IN8#$
Horde Orphan|FLB0d(
Horde Scout|FLz40&Le4R&JW7G&Ms3g&MR4c&N?49%MH4R%M$55$MN4C$J[75$M>4U$N$43$K36x$K-6i$Jv6j$M*4D$N544$Jo6y$M44a$M?4w$K/7-$Mn46$L{4L$M[4i$MD5&$M24q$M$4Z$Jk7L$Jn75$Lz4o$Mw4N$Mk4_$NG4/$
Horde Silithyst Sentinel|G0w@/&
Horizon Scout Cook|FKM-@$
Horizon Scout Crewman|FM9-'*Lr-P$
Horizon Scout Engineer|FKM-@$
Horizon Scout First Mate|FKM-A$
Hulfnar Stonetotem|F?l<P$
Hulking Feral Scar|F8)CM&7sC*&7hC1%7sBy$89C6$8*C5$7qC?$
Hulking Gritjaw Basilisk|(CrDq%C_CF%CbDB%C*DV%CgB*%D#DW%CRAv$CdBq$C}Cy$CTBs$CB@4$CHD<$DKE6$CHDV$CYC=$ClBh$CuC&$CwD)$DIDq$D,Db$BtDP$CABY$BED0$CvB,$B@Da$CND#$D#C9$C9DM$CnCU$CZBb$C[C&$D$@6$D,@,$CC@($BdDR$CIDe$CtBr$DFDa$CaDi$BbB#$BDDO$BpD^$CXDT$CcAy$CsD5$CkBT$D$B&$C)B6$C/@:$C[BV$CBB=$
Humar the Pridelord|*Di3d$
Huricanian|;4aB[$
Hutihu|(JW8d$
Ice Thistle Matriarch|FY5/5%YL.^%Xt/k$YS.v$Y7/>$YR.m$Y./[$Y5.z$Y<.f$Yc.j$Y?0#$
Ice Thistle Patriarch|FY-/#&Y^.q%YG.{$YT.f$Y8/Y$Y>.b$Y=0&$XR/J$Xd/X$Y=.u$
Ice Thistle Yeti|FXt/^&Y2/J&Y7/e%XW/W%YO.k%XR/m$YB.}$Z317$ZB0k$XZ/b$ZE2Q$YB.Y$ZR0X$YE/.$Y5.}$Y3/:$Zp1I$Z62O$Zc2'$Y//l$X}/J$Y%/g$ZS0f$Z=1x$YI/v$Xl/U$Y(/w$YF02$Xg/l$Z<1I$Y@/n$Xn/J$Xc/K$
Ilkrud Magthrull|FM1>a$
Illianna Moonscribe|Fe?DU$
Immolatus|4V;;Y$
Imprisoned Infinite Dragonspawn|-.*2*$
Infernal Sentry|2VU;P$V2<$$VG;V$V.;C$
Invis Firework Helper|U;c0c%;J0p%
Ironbeak Hunter|(Sr;X$V5<G$UF<B$Vg<9$WT:6$Tw;q$S2;?$W'<%$U?;n$TW<4$Y&:K$Tv<I$Y,:m$Sg;a$SN;=$TU;t$Xq;;$Tj<B$W.:U$
Ironbeak Owl|(Q`9D$Qh;D$QK:8$Qt:_$Qu;D$Qu;h$Rf:}$Rp<O$Qn:D$Q7;($Ps9F$QW9q$RD:o$S:</$
Ironbeak Screecher|(Wn9r$Y$9p$XJ9J$Y'9:$Xj84$Y&8K$Y%:<$X_8J$X89V$Wu9E$YX9S$YP9z$XF88$
Ironeye the Invincible|*4c1q$
Ironforge Brigade Footman|G20Aw&
Ironforge Brigade Rifleman|F20Ax*
Ironfur Bear|(8MB%%9e=E%:b<^%9r?Q$:Y<.$9g<k$9j<K$8cBK$9{?a$8ZAq$:1?F$:^=j$:c<A$9r=U$7aAB$:R>H$:^=?$:}>K$:;?$$9r?r$:g=V$9_=[$9_?K$9f?4$:H?I$9z<J$:Y;h$:l<7$:k>a$:%??$7sB3$7yAk$9{<>$:)?-$:C=l$:2?S$:5?g$7sAI$:u<Q$:u=q$:#?t$:J<{$9h<Y$:V<k$;/?>$;$?T$8-B%$:K=,$9c=r$9z=+$:'=`$:f>/$7nAx$8oB^$9g=g$9t@#$:5=#$:@?Q$9m>'$:G>;$
Ironfur Patriarch|(<*CY&=LE?%;BC[%<FD9%=-D{$;sCY$<^Dx$>8D`$=;ED$;_Ca$<sD[$<xDf$:pCj$<YD-$>PDy$<vEU$<OEZ$>9Dm$<NDA$<gEp$<YE.$;`CL$<XDF$
Irontree Stomper|7XO:D%WU:f%Xk:W%X,:)$We:m$X<:z$X#:4$X';%$X59{$X`:?$XV:Y$XL:)$Xg:I$XM:e$X1;/$X2;$$WX:P$X_:a$X0:4$XC9y$Wt:o$X(:?$XH:8$
Irontree Wanderer|7X1:{$X):8$XH:`$
Isha Awak|(@h30$
Jack Sterling|FYX0`$
Jacob|(9jG2$
Jadefire Felsworn|2Qh<='Q2;Y'QH<)&SQ=8%SJ<R%Q`;_%SO<r%QI<1$QU<*$QC;J$S2<V$QD;g$SK=D$QP;j$Q^<#$Qu<A$S6<L$S<<[$Q+;L$
Jadefire Hellcaller|2Y1;['XG<4'Y7;T$Xv;g$XH;o$XR;v$Xd;x$
Jadefire Rogue|2SR<U'SP<p$S><O$S6<H$SN=J$
Jadefire Satyr|2QB;o)QU;m(QN<.'Qg<:'Q;;T'Q}<G&Q_;g$QA;a$QK;}$QZ<7$Q?<$$QH;H$Q0;N$Q+;V$
Jadefire Shadowstalker|2S;<R(SV=C&SJ<W$SQ=-$SR<P$
Jadefire Trickster|2Xy;a(X[;t&Xg;g&Y:;?&X_;}%Y,;X%Y4;c%XC<:%Xn;d$XT;y$Y5;-$XZ;e$
Jademir Boughguard|.>1Ct%=dCf$>jCL$>lCr$>ICL$=aC@$>JCq$?)C*$>GBi$=bCO$=mBq$>7C:$>sCS$=ZC($>XC($=[Bm$>HC&$=GCD$>lC9$
Jademir Oracle|.=^C@$>KBd$>1Ct$=YBk$>hC=$=_CQ$>fCs$=dCj$=_C)$>kCG$>tCT$=oBp$>IC($>5C7$>kB`$?'C($=HCE$>XC($>KCI$>HCu$
Jademir Tree Warder|.>mCL%>XC&$=aCh$>6C:$?'C)$>GBk$=^C'$=YBk$=ZCP$>kC8$>iCv$=wCv$>oBd$=GCE$=_CA$=oBr$>GC*$>FCJ$>GCv$
Jaedenar Adept|FT-<I(T5<G$T%<=$T;=$$T+<r$TG<9$T+<d$
Jaedenar Cultist|FT(<C(T3<u&T+<f%T,<N$TJ<5$
Jaedenar Darkweaver|FU<<F'Tm<R'Uf<H&UP<*&T}<[%U2<_%TZ<h$UU<Q$
Jaedenar Enforcer|FUO<&%Ty<_$UE<2$TM<r$U^<P$U/<h$Uj<>$
Jaedenar Guardian|FT0<E'T+<U%T#<e%T2<k$T><x$TC<p$TN<D$T?<8$T><E$
Jaedenar Hound|2T-<A'T6=%%T@<;$T'<b$T3<l$
Jaedenar Hunter|2TZ<c%To<Q%UV<?$Uh<S$
Jaedenar Legionnaire|2Uh<g%UH<-$Td<d$U8<B$Ui<O$Tm<L$T{<N$
Jaedenar Warlock|FTT<n%U_<5%UY<I$U<<A$Tt<J$U_<U$UK<*$U%<Q$Tj<`$Un<Q$
Jarund Stoutstrider|F4E=*$
Jewel|(9kG2$
Jin'Zallah the Sandbringer|H2)5Q$
Jorb|FCg3`$
Jory Zaga|F[g9P$
Jugkar Grim'rod|FA2Br$
Kania|F2z@($
Karu|FG45g$
Kashoch the Reaver|>U?0>$
Kaskk|6@KCM$
Katrina Turner|F2=38$
Keeper Ordanus|FN38^$
Khan Dez'hepah|FD9@^$
Khan Jehn|F@xAW$
Khan Shaka|F?_Do$
King Mosh|*3&;k$
Kodo Bull|(Cf?2$C;:l$>h>S$Cb;0$
Kodo Calf|(>f>V%Ci?1%C=:k%Cd;/%
Kodo Matriarch|(Ck?/$CA:j$Ch;.$>f>X$
Koiter|FEF7j$
Kolkar Battle Lord|FCT@S'Co@O%D9@v%Cc@r$D.@a$C}@W$CN@p$Cm@c$D-A%$
Kolkar Bloodcharger|FC&55&Bf5+%BQ66%C484%C<6'%C85j$Bq5c$B`5O$C64}$C15P$B;5A$C)69$
Kolkar Centaur|FCBA:$CdA8$CKA2$D2A1$ClA1$D=A($D*A9$
Kolkar Destroyer|FCB@Y$CP@`$CR@q$D4@_$C[@M$D%@z$
Kolkar Drudge|FC^13&C^0v&Ci1:$Cj0t$C}0X$CV1F$Ca1I$Cu0O$CY0U$C_0J$C`1'$CI0W$Cr14$Cc0c$CP0P$
Kolkar Marauder|FBp5x%B-5i%B`5?$Bz63$C#8)$C,54$C'6,$C65Y$BR61$Bb50$Bp57$B=5D$
Kolkar Mauler|FD*@w%D.@X$DD@j$Cm@y$D3@k$Cv@r$Ch@P$C}@j$CN@y$Ct@a$
Kolkar Outrunner|FCn17&CS0u%Cd1J%
Kolkar Pack Runner|FBM6?%CZ6:$C76+$B15R$Bx7L$C=5+$Bq5&$Bs5s$B>5I$C'5}$Cv7b$
Kolkar Packhound|(Bx7L%BO6@%C=5,$Bq5'$CZ68$C86+$B35P$Bs5r$C%6#$B>5H$C#8)$
Kolkar Scout|FD<A9$CZA1$DDA1$CSA($D$A0$DNA;$CvA)$CuA9$CRA8$
Kolkar Stormer|FFU8}'D&65%FI8T%Fp8W%Ez9?%F{8m%CE6'%Cl8=%G=8Q%FK8B$Ff8;$FC9@$G88`$F)8r$Cd8T$C97H$Cz5`$F_8^$Cd8f$FW7p$C-8:$Ct7b$Cp8a$D#83$Cu7r$Cc7X$C[8L$CI8C$C77{$G-8K$Fc8&$C[7p$CA89$D%8D$D+7{$C97`$C+7i$C[7C$C>5'$C35%$CJ8R$F:9<$C}8($
Kolkar Windchaser|FCb@_%CY@z$Ck@W$CdA($DD@z$D7@q$DD@c$Cn@i$D3@e$DJA)$DAA.$CJ@N$
Kolkar Wrangler|FF28<(F$8v'FD7Z'FN92&G58O&D#6'&G%8s&Eu9:&Cp8#%Fb8%%CS7F%CN8U%CD7O%Cn8Y%FD7g$C>7t$D)63$C87j$C97X$Cb8[$C'7z$CR7b$C'7l$C[7i$FA9B$Ce8:$Cv5Z$Fc8>$FS8_$C@8A$C/8>$FW8B$FI8V$CR8B$Ff80$Cb7z$Fi8^$C983$FB97$Fp8@$FX8t$Cs8;$Fx8c$FW7o$
Kor'geld|FL)1=$
Kor'kron Elite|GKy260K}2,(K}1w(L(26$
Korra|(ND<m$
Kozish|FK21C$
Krah'ranik|F[g9N$
Kreenig Snarlsnout|FEt4W$
Kregg Keelhaul|J/K/$$
Krellack|,4M>x$
Kroshius|2Vw;9$
Kul Tiras Marine|FF%/O(Em/K'F,/e%F2/G$F</L$FT/v$EZ/D$Ek/[$Ec/<$F:/e$
Kul Tiras Sailor|FFA/s'Ew/c'Em/i'Ef/H&Eh/{%F1/q%F;/[$E}/x$FD/T$Eh/9$F:0$$FD/e$Es0'$FN/n$FK0%$EZ/V$
Kuz|F;`8I$
Kyle the Frenzied|(?Q<Y$
Lady Hederine|4Sy/{$
Lady Moongazer|EVX>B$
Lady Palanseer|FK;2%$
Lady Sathrah|(gfBj$gcAr$
Lady Sesspira|JPA/V$
Lady Szallah|J6sGr$
Lady Vespia|JQ+@V$
Lady Vespira|J[Q;W$
Lakota'mani|(A=7i$
Land Rager|7.K6K$.04^$.c1n$/I3>$/)3K$
Land Walker|=<MEA%<VEo$<tE}$=EEw$<rEZ$<aEx$<^Ed$<WEH$
Lapress|*0A?K$
Laughing Sister|FMf9#'N.8k'MY91'Mm96%MI99%Mo9-$Ma8t$N?8f$M;95$M`9>$My9$$NC8X$NG8n$N88n$N#8q$
Lazy Peon|FEX2:$Eg26$De1_$DA1c$EK2V$E-1A$Ev1{$Eq1m$D?2($Dc1;$Ep1A$E)1T$EV1F$DC26$
Legashi Hellcaller|2Sy*o%S3+d%Su+)%SG+u%SJ+_$T'-1$Sl-L$T-+;$T$-<$Sv-C$T.+#$
Legashi Rogue|2T(+/'S>+t&Sd-4%St+5$Sp-3$Sn+)$S8+[$SJ+p$T5+*$S}-C$S0+r$
Legashi Satyr|2T,+3&St-4&SA+k&T%+<$S-+h$SB+_$S7+x$Sk+-$S}+#$SB,%$
Lesser Felguard|2Lt>7$M9?9$M=>($M<>7$M#>+$M/>2$Lq>a$Ly>S$M*>Y$Ls>G$Lq>v$L}?)$ME?3$
Lesser Infernal|2A4Cf%@`C)$A#C2$ABCJ$ARC'$AfBh$AmCQ$@LC8$A%Bz$A7B_$A^C<$AfC*$AQCU$@jC0$@uC+$
Lethlas|.>4CN$
Ley Hunter|2@s?s%A8?n%@WC/$A??W$@qC_$@OCI$
Licillin|6Y`=p$
Lieutenant Benedict|FEm/J$
Lightning Hide|(I72&&I61s%I62A%I/2R%I624$I=2M$
Lindros|FM9-&$
Lingering Highborne|APp/#$PD/'$Pd/X$Q*/J$Oq/*$Q9.r$
Living Blaze|722:2&1}:K%25:B%2?:?%2-:)$1e:($21:h$1[:d$1z9s$2M:M$2<:`$2G:/$2:9l$2U9y$1O9_$1^:C$1w:*$
Living Storm|7+`7G$,i3Y$
Lodaeron Sentry Specimen|G.Z2K$.L2,$
Lok Orcbane|F;[9s$
Longtooth Howler|(7k?p%9WC;%7z?X%7_?d%9ABe%9BB/$9TBk$7I?d$9;C%$9/B-$9EBs$7f?:$9/?w$8)?O$8*@%$9WB6$7r?D$8[>p$9@BQ$9_BD$9(A6$9MCH$7Y?@$8n>p$9SC/$95AJ$7z?2$8'?=$8'>f$9gC.$9)AH$9%Ak$7k?K$
Longtooth Runner|(97GO&9%GA&9[H&&:*?F&:$H,%9YGe%9v=,%9bH4%9a?I%:f<d%:l=x%:5?X%9GGV%9:Ge%9oH)%9=GC$;%?L$9UHA$:2<.$:M?L$:^=G$:u>P$:b>F$9h=R$:P>h$:D>+$;$>_$9/G0$:S>2$9EGr$:b=,$:&<.$9;G8$:/?n$9E@c$:e<&$:A?=$9i<f$:f<I$9o=8$:7?t$8qGE$:h=`$:O;n$:U<=$9k?7$:m=j$:[>j$:c>S$:M<_$::<D$9IH#$:p;{$9t<O$:J<@$:Z;s$9rGj$9o<B$9WGq$:8?G$
Lord Angler|J:I3($
Lord Azrethoc|3AABf$
Lord Cyrik Blackforge|F:Z7s$
Lord Lakmaeran|)67G_$
Lord Melenas|2e:AF%e<A3$
Lord Shalzaru|F6PGm$
Lord Sinslayer|JYp;m$
Lordaeron Watchman Specimen|G.H2-).V2J&
Lost Barrens Kodo|(G?8m$HS6:$C+3b$Cq98$FJ9s$C/5r$C)8p$F{9N$BP6N$G.9?$C:8S$F49W$Gb5#$B=5R$C14/$Bp6Z$B=6&$CE5_$I)5d$Bi8:$E?9?$BP5i$Bg6<$Bj7p$H'5$$Hk6$$CE5;$
Mad Magglish|FD[8<$
Mage Hunter|2AWBo%ACBV$A3Bj$A9C2$ACBg$A3Bt$A(C5$
Magister Hawkhelm|JRd,:$
Magram Bonepaw|(A/@i'A5A_'ATA%'
Magram Marauder|F@wAS%AN@_%Ad@u$AEA#$
Magram Mauler|FA0A/%@{AR$A-@k$AF@y$AX@Y$
Magram Outrunner|FApAJ&AJAZ$B+@s$
Magram Pack Runner|FA/@i$A5A_$ATA%$
Magram Scout|FAv@k$AuA($AKAJ$AlA[$ACAT$B5@W$
Magram Stormer|FA5A*%@dA:$AJA;$AKA)$A+@g$A[A)$AA@{$A)A[$@{AB$
Magram Windchaser|F@jAA$@{@{$Au@O$AZA9$A@Ab$AoA2$@rAI$A1Ae$A@@?$AQAQ$A^@c$AAAB$B$@}$AdAQ$A)AT$A:A9$A}@H$A)@t$
Magram Wrangler|F@bAJ$@sA)$AfA9$B-@c$@qA:$ATAC$AP@}$Ao@E$A[AX$A2@d$B&@X$ARA0$AAA/$A^AI$Ae@>$AS@<$@kA2$AR@c$A$AV$
Magrin Rivermane|F?n=#$
Makasgar|FE$/2$
Makrinni Razorclaw|FNX*'$Nt,'$Nj+D$LQ-=$L_)>$NQ*w$Nv,b$O2,n$O#,y$M5+o$LK,J$N`+_$ME+4$NO*Q$M:)$$Nb,&$Nr+N$LL,9$Mp)K$NU*k$N')F$Lc+h$M,)6$Nm+i$
Makrinni Scrabbler|FRP's$Rr(J$QC*($S'(L$Rq(*$R%*H$RV(A$Qc,x$R>*Q$RG'{$S8(($R,'`$Qo,e$S['s$R`([$SK'q$S'(*$RV(2$
Makrinni Snapclaw|FSv'q$Tp*b$Th(f$T2.i$T^(k$T=(8$
Makrura Clacker|FBu/P%CG-n$F#.y$ER.{$GA.{$C[/k$Dg/+$F_.Y$C00b$F9.U$F,.k$Bh-u$FT/1$GW/*$B#/:$FU.r$Ek.s$Cu-x$G/.{$Cv.+$EZ.r$F1.c$BE/)$D--j$Dw/)$Fh.c$C'-o$Cv.c$BN/Q$CH/T$CX//$DF/J$DD-^$Fx.}$DE/8$GA/2$Ct/8$FN.Y$Cv.>$C00O$
Makrura Elder|FI>/8$JA/S$Gi/9$J&/I$
Makrura Shellhide|FC./`$D)/C$GX/:$D</C$C2/9$D:.s$D;.P$DL.R$Er.l$F).s$GE/8$FT.a$C10?$Fh/3$DM/B$G1/3$CB0/$F5/3$F`/*$Cn.F$D`/3$
Makrura Snapclaw|FJc/i$IV/C$Iv/B$J//V$Hg/H$JZ/Z$Ik/@$H^/C$I#/A$
Malgin Barleybrew|J:u71$
Mammoth Shark|)U3+$$P`+r$LW)I$NI)<$Lt)5$R=*a$Qy+L$U%+C$NN)b$
Mana Eater|2A}C:$B$CK$
Manaclaw|.WL2C$
Mangy Nightsaber|(fV?i'fI?n%fD@%$fE?^$fh@%$g+@6$fh?n$f`@>$
Manifest Nightmare|U[c5;'[n5.%
Mannoroc Lasher|2Js5o)KC43'K,5O$Jc6%$KD5D$LS5Y$K#5h$KV4y$L05'$JH5x$K.4S$JY6+$
Marandis' Sister|FA3FV&FvAn%
Maraudine Marauder|FBpF@$BYFA$
Maraudine Mauler|FBqF3&C,Ep&BjF#$CCF:$C:E^$CJF#$C8En$C/F-$BcEp$
Maraudine Priest|FBJFN$B^F,$
Maraudine Scout|FC'Ec$C0F#$B0F2$BhEH$B3El$C(F+$B1F%$BVEJ$C9F+$BWF,$BpER$
Maraudine Stormer|FCNF<%C)F;$CNF-$
Maraudine Windchaser|FBZEw'C2F9&B[F9$BjF*$C7Eu$CCF-$C-Eh$ByF+$BoF7$
Maraudine Wrangler|FC(EY&BRF3%BYE<%A{F3%C1Ee$BUDx$B7F*$BUEP$C7EO$B`E{$
Master Feardred|6SB+l$
Master's Training Dummy|PLU0d'd_DE%BK=j%
Mavoris Cloudsbreak|AKa6Q$
Mazzranache|,AW<K$
Medic Helaina|F<.12$
Medic Tamberlyn|F<213$
Mezzir the Howler|JYe4#$
Mikal Pierce|F<819$
Mill Courier|F;t1`%:z1+$;a1=$
Mill Worker|F;r1d)
Minion of Weavil|G>}/_-
Minor Manifestation of Fire|7El2X$
Mirefin Coastrunner|F?62_(?/2O(?;3-'?+2j%?-3%$
Mirefin Muckdweller|F@'1l'?m2F'?x1t$?o1l$?r2R$?Z2V$?_2E$?Y2b$?u1d$?e2O$@$2<$
Mirefin Murloc|F?32Z-?63/(?42N&?+3$%?42F$
Mirefin Oracle|F?j2@'@%1n'?b2_%@'1b$?j2Q$
Mist Howler|,O{?-$QD>/$PK?2$PR?i$
Mistwing Ravager|(S#)Q$SR+6$S-*I$S3+F$SE*k$Ry**$T)(m$S+)G$T))z$RM)x$
Mistwing Rogue|(Mx0K$Mw1)$N(1k$Ma/G$O+/B$Mk/U$Mn0'$
Mogg|FIK7W$
Mongress|,RW;i$
Monnos the Elder|>S9)c$
Moonglade Warden|F^a7-(_96G'^c6a%^j7_%^25F%^$5g%^A5U%^t6b%_-79%_-6^%_$6t%^j7'$_26t$^t7-$^.5S$[e6($^v7c$
Moonkin|FX+>9&Wl>?&X`>C%WZ>H%Wv>=$X2>*$W`>-$Ww>3$XI=V$XM>0$X^=l$Wt=h$X2>X$Wz>U$XB>W$Wr>O$X^>R$X1=o$WY=m$X4>E$
Moonkin Oracle|FXO=^$WW=q$Wx=k$
Moonstalker|([Q<*'TV?:&UW>z&V$>2%Ul>Q%Uk><%Un>d$Z^<t$UP>8$Ze<A$Zl<I$ZR<R$Um>r$[->'$V#>t$V3?1$V6>L$[$<d$Un>+$[=<%$V??D$Uj?$$Zn<x$Z1=4$U5?*$Uu?+$U?>U$UH>u$V:?%$Vi?<$TE?D$U8>G$UH?+$UO>k$Zr=1$U_>($[%=9$Zf=7$ZK<.$
Moonstalker Matriarch|(^P:y$R{>w$_<:[$_C:d$^e;4$Rz?T$Rk?$$RX?H$^d;#$Rv>A$S(?M$S1?n$
Moonstalker Runt|(Y=?$%W(=x%[/>#%Z(>w%[7=g%Y*>n%Zy>D%WG>?$Wa=d$YY?:$WL=b$[3>8$Y5=I$Z9=o$Vz>($W7=x$Xo>d$Xy=d$YD=C$Zd=x$Vt=v$W{>s$Y-=T$X_=T$WH>Q$ZT>#$W<>'$Zg>,$XU>Q$W;>2$Z(=s$Y)>%$YO>{$Wt?/$W{?;$[3==$Yw?($Xn>G$Xg>/$X5>R$ZW>8$Y2>y$X/?-$Xt>#$
Moonstalker Sire|(T'>6&Su>>$Ry?2$UH>x$T+>v$Rn?R$Rv>n$So>W$Si?B$T#?Y$^Q;2$Su>r$Rj?C$Sr>4$T:>1$RL?&$Ri>&$^k:v$S:>I$TY?6$
Moontouched Owlbeast|F[m0*&Vf12&[a02%VD0'%[c/o%^N05%[p06$Vg0%$Vz/u$[G/W$V[/j$VR0)$VK/c$[i0=$V?/q$[k/D$^C0#$Vf05$^_0T$[q/[$^*0@$VR/p$V^/}$Vx0,$^'/n$[z0=$Va/^$^?/k$
Moora|2U`<?$
Moren Riverbend|F^g6k$
Mosshoof Courser|(O?/O%Md.)%Nj.w%S6)H%Nr/;%O$.o%S3-G%Rf-&%Sw+h$N?,I$M3,I$TD+p$Mg-4$Sm,9$N@-4$R_-@$MW,Y$MW-T$Sq,e$T#+_$NH-C$Rj*K$T7*m$SQ)j$ME,I$Mj,k$T$+M$S(+-$Mg,&$Mz,&$OB/Y$S=-Y$T.+T$S%-@$MW,7$R<-2$RN*/$Mg-D$SC(e$NP-h$Mw-R$SY,Q$N>,9$N$.6$St.%$O)/2$S2-_$Rs-+$N.-y$O9/B$Sc-b$N-,G$NN-y$S*-U$MR,I$SQ+D$RP-2$S1*n$N--U$MT,}$
Mosshoof Runner|(Oe1H&P01J%PO1a%O(1a%O91s%Pg2%$NK2p$PE1S$P:1e$P'1z$Oy2,$Q41C$P{1c$P>1C$PK1K$PM1}$PX2D$OI1f$P11V$PY2%$Pk1n$OQ1O$Nr1o$
Mosshoof Stag|(N,/l$Mk2c$NH1g$Mq0y$Ms/i$
Mottled Boar|(ER1j)E/1e(DT1d'E@1^'E%1Y&EE1p&E51s&EC1Q&EN2*&E22&&DJ2)&Dh1J&DI1m%Dx1M%EZ1z%DE1y%E'1l$E?1v$E'1J$E/1S$D`1Z$E@2+$EX1Y$E72,$EP1R$Ed1c$DM24$E.26$E71I$E.1@$
Mottled Drywallow Crocolisk|(;r4q&:s5m&<+5V%:w4d%;v5m%;I5C%;.4i%;X5<%;Y4Q%:b5e$<$4f$;>5N$:w6%$;15#$;g5X$;76#$<%5w$<)4V$;e56$:`6%$;f5C$:}5Y$:i5J$;m4E$;L4C$:}5'$;p5M$;Y5_$;a4h$;l4U$:`5t$:v52$;E5W$;r5?$<'6+$<'5d$;E4q$;l4c$:l5T$;<4y$;%5y$:c5+$;{5H$;l6*$:t5?$;o5z$;<5/$;$5L$;{4M$
Mountain Cougar|(<t<'(<t=D(<t<Y(<Y;Y'=%<2&=%;v&=%<g&<i=9&=.=d&=+<'$<U=;$=#;`$=+<t$=;=`$=D=U$<l<l$<l=#$=+=+$<Y=C$<k;q$=+=L$=3=T$<t=+$=#=3$=#<I$=c=k$=+<@$=+<Q$<u<@$=+=;$=U=U$<t;E$<t;h$<x=m$=+;h$<e<c$<t;V$=L=_$<h;A$=#=T$=S=g$=Y=y$<l<8$<d<t$<Z;D$=#=#$=+=p$<l;`$
Muck Frenzy|(Af1f'Af1r$
Muckshell Clacker|F<=2K&:J3,%:v2F$;m2V$<s3a$:[2h$=&3q$:Y25$<E2s$:I2i$<12-$:Y2r$<G3L$<13/$<02D$<k3N$:J2F$
Muckshell Pincer|F:)20':Q2{'9w2A%:B2y$:'2F$:K2Z$:L28$:11O$:p24$:;2($:+1j$:41t$9s2($9i1v$:_2?$9x1w$9p2;$:/2<$
Muckshell Scrabbler|F:M2s':>2p%:Q2i$::22$:K2)$<J2Y$<B32$:c2,$:g2`$9z2E$<[3;$:B39$<n3s$:B3)$9s26$;$2=$:(2=$<*2k$:(2%$9y2-$<.3&$<92B$<V3`$:'1_$
Muculent Ooze|U3*7b$3B82$3u8O$2z8i$2k7r$2r9N$3$8C$2v9,$0j7q$3h8($1d7b$3j9#$
Mudrock Spikeshell|(?K3)&?{2-%=u1y%@41p%?82?%?j1x%<z1h%?n2l%?{1}$<k1U$=31m$@,2V$?r28$>N2'$=f1[$?*1j$?+26$?y2^$>r1Y$=f2$$>s28$=x1C$>e1f$>`1x$=g1l$?<2}$@(2F$?12t$?21u$@%1V$>f1Z$?X3.$<S1Q$?o1Z$=b1F$<`1T$?[2,$
Mudsprocket Bruiser|F9N4x*9@4u$9E5'$
Mugglefin|JO7?G$O.?^$
Mulgore Protector|F=m>:'=u>H%
Murderous Blisterpaw|,1L3-$
Murk Thresher|(<O3@%=@48$<)2`$<:3%$<U3Q$<n3>$<J2T$<;2l$=$3`$<f3k$<b3F$<{4)$<Y3x$
Murkdeep|FTa?c$
Mushgog|9;dA$$
Mutated Venture Co. Drone|AI}5b%
Mylentha Riverbend|F_66`$
Mystlash Hydra|UQv@V$PDAB$Ph@w$Qo@t$R%A-$R>A=$Q?@f$Qg@g$QwA9$
Nag'zehn|F5s4;$
Nagulon|2D<3M$
Nak|F;08n$
Nal'taszar|1MfC_$
Needles Cougar|(754g&6y5F%9%:y%7=86%7=8s$8r9Q$6.4^$7@5}$694?$7T6E$:P;F$6(4H$9p:j$6A5>$685($6e8O$8h9Z$6Y4_$6Z5Q$8Q:q$755=$8?:h$9Y:s$7`9_$:.;8$7{:9$9r;C$7&7t$7C5)$8*9z$6:4l$7E56$6W6`$83:%$7`9:$7g:)$
Nether Maiden|2AcCU%A8CU%A1Ck$ATC[$AiC+$AnCM$A'Cl$
Nether Sister|2A-C*%@SC=$A:C'$
Nether Sorceress|2@cCC&@VCF$@hCS$
Night Elf Wisp Specimen|G/;1t'.t1f&/51g%.n1P%/,1c$.}1b$/$1U$
Nightsaber|(dCAE'dhAZ%d5AL%e<Ak%d,A3%d%A%%dWAL%d-AB%dO@?$dp@O$d%@5$di?K$e1?:$dMA3$e3?+$dr>{$dr?2$d6@6$dhA)$dF?o$dL?y$co@t$d>?f$dz?;$dj>r$d5?o$e)A[$e4Ab$
Nightsaber Stalker|(cIC#&c:?^&bOAS%dOC9%dgB}%c/?l%c:B'%dZBv$dEBx$bsB&$byBV$baAK$c/A&$bbA[$c1@g$c#@W$bnB4$cCBr$dcC:$bwB?$c2B<$c(?w$bjAS$
Nightshade|(eNE/$
Nijel's Point Guard|FFIAE%FyAC%G$Aj%FdAL%G#Aa$G8Ac$G<AV$FpAj$
Northspring Harpy|F=dEw%=gER$>6E8$=tES$>AEQ$=oEG$>%EP$
Northspring Roguefeather|F=eF($>/E/$>HEX$=`En$=tE9$>4Eu$
Northspring Slayer|F=qEi$>>El$=bEy$=pEt$>KE_$>&EI$>4E}$
Northspring Windcaller|F>,Ek'=wEp&=vEY&>:E`&=gEc$>.EM$
Novice Warrior|F?p<Q+
Noxious Flayer|(=73,%<x2[%>45-$<v2m$>14)$=625$<f1e$>V2:$?K3D$?A3D$=V2B$?J3S$?&3A$>p2w$>E5S$>75O$>%46$>/5V$=z27$=T3b$
Noxious Reaver|(<R4K$<V6'$<85e$<_5P$<i5)$=54d$=d4_$>#4L$<e57$<K4w$<G50$<J4k$<F4H$
Noxious Shredder|(;Z5+%;u4b%<(5#%:d3x$;t5W$;F4W$;`5l$;_5H$;N4a$;F50$:J3o$;s5{$;O5K$:W3m$<$57$:m5u$;,57$;B5d$:U4e$;45P$;p5+$:}4x$:g4,$:}6;$;,5j$;U5c$:V46$
Nozari|..f1t$.,2)$
O'Reily|(3@0S$
Oakenscowl|7brA'$
Oakpaw|JLw9^$
Oasis Snapjaw|(CJ7{*Bz5Q(CS81(Bq5A'CF7[&Bg5H%CG7j$C&5@$C[8($Bo5V$CX8;$Ce8/$C?8($CA86$C.5I$C=7W$CQ7e$
Occulus|..x0y$
Okla|FG-5%$
Olm the Wise|,W5:K$Wm9i$XI9A$
Omgorn the Lost|J.T5i$
Oozeworm|,:T5d$
Orgrimmar Legion Axe Thrower|G1'@,*
Orgrimmar Legion Grunt|G1)@''
Ornery Plainstrider|(Af6%&HO8K%Az5M%A04b%A=5L%H+8E%H/8`%Am5@%H}3u$AQ7G$Ad3r$@}5Y$B67,$Bi8:$DW4%$Al7/$A(4>$DM3u$FB9y$AY5;$AZ4D$Aw69$H:8W$Iq4y$It5?$BZ7e$B(6<$AM7.$F=::$HT3i$A'5?$A75i$A*4}$E[:d$AL4L$Ar5k$Ik4I$He7}$H$9?$Eg:O$Al7A$IU4_$A[3X$Dy3z$H:8{$HT7Y$B#7>$BL7s$AD5m$Ae77$IK43$Gj8g$HK8Y$E43n$J)5?$H19?$B#7.$A&5o$IW4=$E{:P$
Outcast Necromancer|F@/As%@/BC$@,Ad$
Overlord Ror|FPP:i$
Overseer Glibby|FIO5E$
Overseer Gorthak|FM<4;$
Owatanka|(?E78$
Pack Kodo|(IM7w%8O:+$
Palemane Poacher|F?h?>.>e;v&>[<)%>[;i%?o?F$
Palemane Skinner|F?p?E(?o?/'>h<h&>X<g%>Z<*%?f>}$>h;q$?U>b$>g;`$?e>a$>Q<&$>c<t$
Palemane Tanner|F?_>[)?g>}(>j<b&?s?1%>d<X$>b<g$>j<t$>Q;z$>X<($>d<.$>e;i$>b;y$>W;p$
Palomino|(@`3O$
Patrick Mills|FM:-'$
Paval Reethe|F<y4p$
Peon|FDz5%-De4z(?a9B$FL3i$FO3Y$
Pesterhide Hyena|(8j85%7%8,%7S9b%8*9w%8z9J%6w8F$8m9W$6I7Z$7%8?$8z9>$6p8$$7-89$8j8E$6x8^$7p:*$7%8f$6o8Q$8q9<$7h98$7.8h$7u91$7A9X$7?8l$7b9u$9)9g$7u9C$8.9X$8d99$7A8/$7P9<$8I7{$7F8A$6J6Y$8z9d$6`8<$6b6m$6W7h$6y9&$8R9X$6s8i$6f6`$
Pesterhide Snarler|(9x;7%9V:R%7H4s$734^$9+;8$6b6%$:';#$6K4;$:0;+$7&4h$6I5G$7$4I$8`:k$6h5>$8L:8$9w;O$:?;/$644e$9K;<$7B6-$6z4X$664}$6Y55$6o4_$:L;T$6K57$6R4j$7*4R$6)4L$8G:G$6+46$705H$6}4?$8E:'$
Phantasmal Lash|U[i55'[v5@$
Phantim|.OT3Y$
Plainstrider|(>B<h%=x=D$=4<l$>P<I$>H=+$=g<'$>&<@$=U=#$>&=+$=_<0$>&<t$=o<@$>.<l$=<;y$>.<}$>P=#$>?<8$=U<8$>&=M$=o=+$>7<c$>P=D$=g<8$=g<l$=_=;$=x<I$=L;y$=D<'$=g<Y$>V=+$>?<}$=x<Y$=<=+$=T<Y$=D=#$>7<Q$=<<Q$>?<I$=U<l$=L=L$=U<'$=g=T$>7<@$=T=3$=p=L$=p<t$>&<c$>/<Y$=D=3$=_;y$=3<H$>7<t$>P<8$=L=<$>7=_$=U<H$=x<l$=D=D$>@=T$=w=3$
Plated Stegodon|)1I;D$01;y$1M<Q$1;;S$0p;u$17;w$0p;T$
Pooka|FIF7_$
Prairie Stalker|(BK=/&A)=#&A1;G&@j>[&Ac=[&AE</%A,=R%B;>B%Ag;w%A.<n%Ao=7%Aq>2%C=>a%AB;{%AF<C%BR>W%@e=c%?j:{%Ao=e%@[;7%AI;m%A9;M$AY>&$AA;[$BH<@$Av<k$?_;9$AB<}$AR<^$AT>b$BF>G$@t=y$?0:s$A';d$?4;4$B==#$@d;G$BU<s$A[<k$@p;g$@A;$$B5>W$AW;r$?_;N$B0<M$AK;_$A[=L$?y;$$>k;T$Ap<I$A5<C$Am>&$?B;K$@%:v$@T:Y$AF;A$A?;0$A0<Y$@n=T$@<:u$
Prairie Wolf|(?'>$&@,={&>t>:&>@>k&?F>Q&@B=^%?n=l%?P>C%@;>:%@n>,%?<=p%?2>L%@`>O%@(>:%?x>K%>s=-%>f>N%?Q=d%?>;U%?2>'$>4>p$?l>O$>R>-$@F>@$?z>Y$?*<H$@.>S$>G>X$?;>>$@b=f$?9=R$>U=b$?d>9$@Y=}$@9>H$>l>d$?2;h$?*<%$>W>l$>0>b$>s;e$?2<?$@=>W$@Q>8$>z<@$>X>Y$?@;i$@_>9$?,=e$?A>7$?B=g$?$<p$?_>C$>E>=$>s=I$>s;q$@Y>c$>%>o$>t=f$>W=x$
Prairie Wolf Alpha|(C*=0&@&:+&?1:A&?@:a&?v:K&DC<U%By;N%@+:d%C<;K%?B:5%Bj=B%Cy=4%?-:m%?{:Y%?v:4$D9<2$@1:8$C&:t$Bz<k$DM<H$BI;u$Dh=x$CT;G$?q:'$D'</$@::g$?e:[$Cw=q$?D:I$?f:n$D4=4$@::S$?::)$DL<)$CM<4$@7:/$DV<Q$CE;x$Cm<I$Cj?+$CA;W$D_=p$@.:n$Dy=g$?J:0$Br<%$Cd;M$C0=)$BV<($DB<A$?-:Z$C%;>$?W:;$C+<^$D$>.$D>=S$Bb;Z$D7>E$?S:($Bg<^$
Pridewing Consort|(JP@t&K4?v%Jo?P%Jb@.%K*@G$K8A:$K(?X$Jz@P$KT?f$
Pridewing Patriarch|,KJ?g$JM@W$
Pridewing Skyhunter|(KK?k'K@?`%KA?t$K.?p$J{?h$K<?Q$
Pridewing Soarer|(JL@X$K3@U$
Pridewing Wyvern|(Jk@#%Jm?b%JI@l%J`?x$Jw?R$JX@k$J_A#$JU@%$Jj?V$Jk@5$JX@6$
Primal Ooze|U0w:*%0}:w$0F9`$/g9K$1z9M$0o9X$1*9G$4A;K$3f:Q$0t:n$3H:.$1Z95$2D9E$1?9'$0j:p$119k$4>:($1-:B$34:.$0X:I$0v9N$17:g$3s:^$0b9F$0Y:_$279+$
Prince Kellen|6E}?w$
Prince Raze|6NN5K$
Prince Xavalis|2TX<[$
Prisoner of Jin'Zil|FEf<p&
Privateer|F:v1.*
Pterrordax|(/19N&4l:7%4d9T%/19G$/R:}$/C9W$4v9U$0`:$$/):v$4x9H$/3;#$1<:8$109s$0v:q$4o9N$2f9C$/B:n$/;:v$/J9K$5'9M$/J:3$/8:3$/K:s$
Pygmy Surf Crawler|(CB09(C^0$'F1.u&C=0S&Cd/r%Fk.y%G</>%CL0.$CA0E$C80`$Fw/B$G-.s$ER.t$F/.`$F=.O$Fc.V$FG/:$Gb/3$FT.P$Ch/`$FZ/:$Fo/7$Fh.j$Fv.k$Cn/m$D</I$Em/#$EL/5$D^/:$G8/&$G./B$EE.}$Ff/B$G6.v$Ev.l$F=/0$FM.{$
Pygmy Tide Crawler|(Y_?N)Y4?H'X+?S'W{?c'X@?c&Y6?Y%Y@?T%YQ?T%X5?b%X5?p%XH?l%Y)?c%X_?k%Yi?L$Wo?g$X(?m$X:?U$XN?_$Xp?l$YE?H$X`?Y$Yg??$Y#?N$
Qirot|Y7)>?$
Rabid Blisterpaw|(/14n',s6+&/;4d%/B4Z%-#6%%/04z%-t6x%-36a%-O53%-j76%.z4p$,i7M$/[4L$+m4-$+N6v$-N7)$,W4/$.N7w$,X5x$,I7a$,67K$+`7>$+b4q$+`6h$+p3t$/[4v$-D6h$-`59$.P77$,H6D$.r7F$,n7,$,E5{$0&5'$-T5H$+_6U$.?6o$..7;$+r5h$-#6v$..7&$/l3N$.?7h$.K8A$,m6C$,^7?$/D3B$/B3u$,h3c$,76C$+_6x$,{5s$+p4L$-[5/$+p4_$+p6v$.B7?$.*7`$+`7O$+p4<$
Rabid Bonepaw|(CwC0(D9Dv(
Rabid Longtooth|(=/E4%=DEL%>)Dc%<hEZ%=#Dw$<tDF$;hC`$;SCh$<iDm$;tD8$<vEr$>ADa$=iE9$;DCK$=6EZ$=/Do$:tCl$<<Cj$<ZDU$<dE&$>.Dt$>WD_$<DE$$
Rabid Shardtooth|(U21[&UI/V&U(1A&UQ1Q$Tk19$UB1S$Tg0=$Tx0h$U/0{$UJ1^$U:1:$U'1&$U71L$U:/[$U010$
Rabid Thistle Bear|(Vy?2&V%?2&Yw=L%UK?5%U(?A%Vk?%%Yk=?%Tf>k%Ug?6%[#='%Z`=R%Z5<c%V%>N%Tv?4%V*?'$Zw=A$ZY<T$W_?8$VR?7$[1=k$ZA=A$Uz>d$V+>W$Z2=U$Zg<P$[C>A$VQ>{$T`?*$UU?:$Z&=@$[&>5$ZW<H$Zf<{$VT?+$Zv<J$Z>=U$Yv=^$Z1>$$V@?&$Zt=x$Yj<m$Ud>K$Z&=1$UD>}$Ut={$[+=a$[#<@$WG?2$V^?3$ZS>%$VD>&$Zm==$[:>+$ZR<7$Vy>s$Z%=^$W2?:$Zj=,$V6?*$ZJ<s$
Rage Scar Yeti|F;KB[&;WBw$;rC,$;YC)$;fC6$;jC#$
Rageclaw|FdMB8$
Ragepaw|JP[:p$
Ragged Owlbeast|FYJ6E%YZ2O$XP3D$Yr58$Z-4D$Y{3J$XQ3s$Yg24$Z&3/$Yb5@$Yv3v$YE3($X{3u$Z24d$X:7@$Yk4N$Yz5Y$Ya2$$Xb78$Y#4-$YX4($Z#4t$Y=5L$Y#3R$YL2c$Xk5j$YV58$Yd3[$Yb45$
Raging Cliff Stormer|(KF@I%KV@.%I0>+$K*=4$Ka@^$KQ@8$Kf@4$Hz>C$J^>q$Hp>L$Kc@?$I?={$KG@Y$HE>[$Js=S$J??($I:?$$I^<G$K7@0$Hd>S$Ig?*$J2<@$KU@K$ID=I$J%<0$KU@W$Jr<`$
Raging Moonkin|FX3=W'XV=s%Wq>-$XR>($WG=y$XE=_$Wu=x$X9>,$X*=y$W_=x$WO>&$X?>%$X*=g$XZ=U$XL=y$X==k$XG=n$Wg=p$
Raging Owlbeast|FZf0l&Zx1j%Z+1B%Z80t%ZN1%$ZD1z$Z}18$ZP2%$Z70a$Zy2#$Z52f$Z}1+$Z115$ZI1`$ZM0S$Zu1s$Yl1'$
Raging Reef Crawler|(Rx@n(^+;r&^C;t%S$@_%S-@R%^+<#%^[;p$^E;^$^i;m$^U;h$[v<1$[k<$$S0@7$RvA%$
Raging Thunder Lizard|(E@D:&D@BY%BdA'%E_Df%BvA?%BL@n%C.@j%DnCr%DkE4%DFCR%C3A:$DRBy$E%C[$ApAL$D`D>$BG@V$A7E'$E#Br$EwC}$EkD<$F=D?$EGDI$ARDN$DmDV$DHD,$AyDV$D;B/$@{E'$DEBr$B9@h$C-AT$AxA+$B{@C$AjAV$C/@Q$B_@t$E/DL$FKD,$Bq@}$EYCL$B[A_$AdDM$C=A[$DhD'$DMCd$DnBK$EqD2$BUAT$Bi@M$E+DW$AJE:$DxE$$B$Dg$EICl$C'@w$D}Ch$EdC;$EWCf$AADY$EDD$$
Raider Bork|FK01r$
Raider Jhash|FDl1k$
Raider Kerr|FDm1k$
Rak'shiri|,_527$
Rakaiah|2U;<F$
Ran Bloodtooth|FK+9p$
Rascal Sprite|2eEA+'e4A+&e,A2$
Ratchet Bruiser|FCb3-&D,37$Cu3p$CP3L$D#3a$D43?$Cd3l$
Rathorian|6GG7[$
Ravasaur|(/k9'&0t8s%058w%0:9+%0K8F%1>8D%148N%019M$0(9G$0q9.$0W97$/x8m$0B8h$0`9.$079D$0L9'$0n8A$1?8_$0{8_$0%8b$0*9/$/o96$0/8i$0y8I$/y9D$0@9<$0P8v$0V8_$0>8B$1;8j$
Ravasaur Hunter|(1d8r%1Z83$2$7r$1v8n$248P$1S8J$258i$1H8v$1p8-$1J8+$2'8k$1w8Q$2*84$2F8C$2.8W$2%8G$1K8g$1d8<$
Ravasaur Matriarch|,0x8y$
Ravasaur Runner|(0k8R%0G90%0V8N$0'9($0K8F$0P8i$0896$0+8o$1*8e$178e$0-8R$0u9%$0$98$0=8d$/v8w$/r98$0'8C$128m$0W9%$
Raytaf|3O8+u$
Razorfen Battleguard|F:'7j)9e7T(:88''9m7t':&7X&9M7P&9L7z&9=70&9$7U&::87%9p8.%8h7H%9o7K%:/7t$9U8&$9>7x$8s7V$987V$927J$9;7g$8n7a$9f8/$9n8<$
Razorfen Servitor|F9h9&&9l93$
Razorfen Thornweaver|F9A7R'9<7d%:;85%9^8+%9q7M%9h83%9b7Z%8j7J%8h7f$9S7I$9=7r$9N7t$8x7N$9E8'$9%7W$
Razormane Battleguard|FGg2%)F<2U'Gu2&%F02[%GX1y%Gt1`%Gc1h%Gm20$Gn1p$GN1z$GY2.$GO1m$
Razormane Defender|FF84y(FH4@'E}4P&F54D%FF4G$Eo4N$F=4N$Et4C$Ek4E$FB4f$E}4_$FD5-$
Razormane Dustrunner|FGe1x'F?2R'GZ1m%Gp1j%Gt22%FB2a$Gu1t$Gj20$
Razormane Geomancer|FF:5))FJ4L'FA4D&FM4?$FD4x$FK5'$F34t$
Razormane Hunter|FF65X%FH4g%F$5J$FP4@$FT4k$F$4F$F85z$
Razormane Mystic|FEu4V(F*4[$
Razormane Pathfinder|F;[8k';d8a%;d8C%;^93$;P8V$:w8E$;O9$$:x8n$
Razormane Quilboar|FFl1&)Fg1>(Ff0n%FU0r$Ff1L$
Razormane Scout|FFZ1g)Fd0x(FW1s%F`1?%Fp1=%Fq0z$
Razormane Seer|F;B9?'<#9K&;`9Z%;.9-%;O9A$;t9W$;U9j$;U9P$;=9Q$;y93$;+8^$;J9L$;48n$<)9=$;=9$$
Razormane Stalker|F;59#(;I97';-8i%;<8i%;,8x$:}8c$;s9F$;E8g$
Razormane Thornweaver|FE}5G(F65`&F85q%Es5a$E}5V$FD5i$
Razormane Warfrenzy|F;z9O';U9C';V9^%;z9@%;F9K$;k9X$;H9<$;M9d$;?9A$
Razormane Water Seeker|FEw5I)F55k&Ex5Y%F.5x%Er5C$F:5s$F<62$FE6#$F05K$
Razorspine|F>w2V$
Redrock Earth Spirit|7=z<%&=t;s%Ct1j$D(1p$
Reef Crawler|([Z=b&[F<w%U,?b%U6?n%[X=D%[_=s%Tq?^$[M>%$[b=9$TU?g$[P=O$
Rex Ashil|W3e@`$
Riding Horse|(2D3D%
Riding Raptor|(2B3L$
Riding Spotted Frostsaber|(e<E0$
Riding Striped Frostsaber|(e=E2$
Riding Striped Nightsaber|(e=E0$
Riding Tiger|(2C3F$
Riding White Stallion|(2(2l$@`3M$
Riding Wolf|(EH6R%2B3L%
Ripscale|,;&3s$;84x$
Risen Husk|A>;2Y%=i3N%=G33%>*2e%=}3_%=Y3-%>`3<%>G3P$>P38$>A38$=x2q$=J2x$=p2e$=n3c$>Q2p$>830$>?3X$>P3I$>H30$>/3Z$
Risen Spirit|A=z3?&>X2i&>A3E%>R3-%>;2j%=_3R$>%3T$>.3K$=M3C$>(2V$>V2X$>G2h$=c2`$=U3:$=C3)$=[3B$>a3&$=p2r$=e3Z$=p2V$>O2L$>G2F$>U2x$>G2z$=U3J$>-2J$>e2_$
Rizzle Brassbolts|F4k3,$
Roaming Felguard|2JT6&'LF5C%J_6,$JS5t$L>5*$LQ5I$LA57$L'5O$K*5Q$Jp5o$K=5/$Jn5d$LQ58$K64g$L%4y$
Robotron 3000|P8Q:)$
Roc|(103^*1(3j$1f3V$2,3n$2O2D$2&4D$2U5B$1h1h$2&6J$1O5F$0z3d$2.3b$1^2-$
Rock Borer|(C.FM'BxF:&C$FF%C#FY$
Rock Stalker|(0YAv&05AL&0'AQ&1(A)&0JAi%0=A#%0dAY%/k@k%00B*%/q@V%0Z@c%0jAr%0)A/%0j@e%0TA$%06Bf%0@Aw%0JB=%/uAZ$0YBO$/`AQ$10A>$0{Ae$0MC:$/fBv$05B<$/{@h$16AQ$1-B'$10@E$0R@u$0zAC$/UAc$/nA%$0G@g$11An$0%BI$0aA?$0>A2$0HA2$0X>c$/s>i$0#A#$0OBt$/sA:$0>@b$0{@6$0.@r$0PBH$/eAg$0YB:$0VAE$0.BM$0PB`$0BBv$13A5$0k>v$0{@O$0a>Y$0O>X$
Rock Worm|(B}FK&C,FY%C(F:%BxFA$C9FC$BnF7$
Rocklance|HC,53$
Rogg|FJo1U$
Rogue Flame Spirit|7J:B&%I5B&$I:BH$IsBA$J'B/$HuBM$K#A-$
Rogue Ice Thistle|FZ/37%Y{4'%Ya3o%Yb5)%Yt4k$YD6T$XO7:$Ya3K$XK36$YV4=$X{3X$Y64)$Yr2-$YA6;$Xn6;$Yd4D$Y_2e$Xi4.$Y65@$YC2o$YN6{$Z<4A$YL4}$Xl3F$Yv2C$Xj3_$Xp3P$
Rogue Vale Screecher|(7}D#$9>DF$;$E0$8KC}$:ID:$9)Al$:XD;$:vDx$:nDC$9QD:$9[By$9GD5$95DA$97Ca$9XBK$;#Dh$98AJ$9>C.$9KB6$;&DW$
Rok'Alim the Pounder|77f9R$
Roland Geardabbler|FKM-A$
Rorgish Jowl|JOj<y$
Rotting Slime|UL26Z&KS6X%L?67%K?6Z%Kf76%KR77%JQ7P%Ku68$Kg5}$Kh6E$KF6v$JL7C$J[7/$KE7-$Ke64$Lf6#$L06E$K>7[$LX6'$Kb7D$L26/$Kk6o$JO78$Kp6+$Jh7L$KV6x$LH6@$KE6g$KM7@$L)6:$Ki6Z$L25}$K_5q$
Ruk Warstomper|GBW=i$
Ruuzel|FR?AX$
Sable Jaguar Specimen|(-d1x$
Salia|2Ub<?$
Salt Flats Scavenger|(5j1i&5N3y$6A3S$6<2`$
Salt Flats Vulture|(4[3q$5B2E$3l2o$5B27$3g3$$4z3s$
Saltspittle Muckdweller|FO2?B$N}?`$
Saltspittle Oracle|FO$?I&O3?J$OA?J$
Saltspittle Puddlejumper|FNu?R%O.?^%O0?8$O*?C$OE?c$
Saltspittle Warrior|FO:?a%O(?A%Nt?L$O<?8$OC?D$
Saltstone Basilisk|(5[3t&6O3<%6k36%5t2a$5o3($6Z3b$6@2x$6;3+$6130$6g3L$5j3k$6*42$6K3R$6<3T$6J30$6.3A$
Saltstone Crystalhide|(4&2{&3t2k&3i2z&5p2B%3i2n$3i3*$3v35$4Y1s$5[3%$4,2o$6V2o$3u3)$5'1d$5L2=$433/$4l3c$6D2$$5I39$5F2r$5d3@$581v$6)2B$5p30$5}1v$4t3R$4i4/$681y$4U3c$6w2g$5Y2p$5C2h$6[2a$
Saltstone Gazer|(3u2q&3l30%3w3&$4,2D$3k2i$3l3$$4$31$3v3^$4*38$4<3'$3c3:$4a2?$3a3.$3d2x$3a3q$
Sand Shark|)J1.Z$Jv.c$AR.,$CA1g$I,.X$BV-U$Gu.e$EV.4$Dr-L$
Sand Skitterer|(3J>D&2m@i%3O?1%4Q@6%4H?-%3[=Y%3rB/%46Aj%39>3%4&?J%4:?P%3j?Y%3AAX$4Q>s$4EA`$3OAS$2t>q$2V>Q$2x>W$4+AY$3Z>U$2a>=$4y?U$4;AO$4=?u$4WAD$3Z>h$4*?x$2x?,$2u>{$3%>N$3t?#$3;A$$4*?b$4`@+$2i>H$3OA`$2Z?'$3d?v$2g>d$4M?W$39AJ$3a>r$4h?L$3g?G$4'>n$4L?h$4F?J$3B=p$2c>{$3FAA$3*=r$4D>z$3y@&$2x>'$4BAC$4i?s$44Av$3t?u$3V?o$
Sandfury Axe Thrower|F2#5J&2z5p%2-5X$2[6&$2V63$2F6#$245P$2g5&$
Sandfury Firecaller|F2M6)(2I66&3'5k&2n4{&2Y6#%2`5u$2+5K$2y58$2#5W$255G$2+5@$1x5H$
Sandfury Hideskinner|F1y5A%2j5)$3'5X$265Y$1s5O$2X6:$
Sap Beast|UM5BU'M$BI%LwB&%MrB%$M(Av$M=BE$MpAn$M3BE$MDAu$LxB:$M,B9$M:Bi$M[A_$L)@d$
Sara Pierce|F<91<$
Sarilus Foulborne|FGH7T$
Sarkoth|(Dy2@$
Sarlek|FKe1?$
Sarok|FK21C$
Savannah Highmane|(E;5P$E85Z$G.6o$F(6S$H$70$H(7$$
Savannah Huntress|(E>5`(H07-'FX6}'G+6e'F-6Q&E15`%H/6w%Eo6'%Gs5B%EA5l$FN6b$G-6V$Ew78$E.5w$E(6o$G66Y$E95I$D}7'$EQ5Y$E45S$Gz6}$F)6_$Es6a$E)5k$EK5l$Ek7>$Ek74$F[6m$
Savannah Matriarch|(Dr3Z&Dd3^%DK3i$D_3B$Dx4=$Da4%$Dh3S$
Savannah Patriarch|(HF8[$HL7v$Dl3b$Gu8A$Gt8k$H59&$H)8_$
Savannah Prowler|(Da9)*H85`)G'9_)H05y)Ey9[(G}5H(H95H'D>8t'Dk94&DE93&G29n&HM5x&CT8u&C84B&EX9Q&Dl8i&H%6(%H06-%E)8d%Ff9e%FJ9Q%IV4'%Iv3/%FX9E%Co8o%H45o$DJ90$Fu9_$HE5w$Dq9;$DN4:$EH38$Em3;$Ec3:$D{8Y$J)30$Ib37$Em3G$CS4m$ET93$D+4K$C:4U$EV3B$
Scalding Elemental|78=8B%7{82$8J8E$8,8)$
Scalebeard|*Q/-,$
Scorched Basilisk|(H8B:%H.By%H+B[%HJBh$H+BG$GzBM$H#B'$HABv$
Scorching Elemental|71l:U%2D:V$2U9y$1x:c$2J9q$2B9z$1n::$2M:;$2I9d$1d9n$2/9d$
Scorchscale Drake|.964<$8L3($8p4t$8y3a$
Scorpashi Lasher|(C0BP%AJE1$BQA'$C&@q$Bg@t$D'@,$BnA$$CaB#$C0B9$C`Be$B{AW$BuDa$D?Dp$B=@q$CQDU$Bk@_$BhA7$CuBw$AUE=$AQD5$B#AB$BsAn$A[DR$CdD8$CvDD$
Scorpashi Snapper|(Dw@u&ELA[%EXAP%E#@`%E9@j%Db?j%EYAB$FRBt$E>A^$G&BT$FCB$$E:B6$FSB&$E#@$$FoCA$EvC*$FlBT$EG@o$DmAu$E`Am$Eh@z$E>@z$EQA$$G;CX$E*A7$Do@>$DzAw$BCAn$DxBD$EQ@h$F4C+$Da@w$Di@%$G/CQ$DhA^$B@BH$F0B^$EsAj$G6C&$DWAs$Dg@5$E{A%$F;Au$DxA9$G,C@$B=Bq$E0Az$E7@P$F*An$DnA9$FlBb$Dx@F$EtAS$EYA*$EuA8$EPB4$FYC)$F;A1$F2AJ$AwC7$
Scorpashi Venomlash|(?wCS$@ED3$@FCy$A'B5$@cBy$@mFC$AcAp$@gF;$@JBy$ATB5$ApB$$ABB*$@GBf$@%Cn$A^BN$
Scorpid Dunestalker|(.@7.$/N3d$/}4M$/)7O$/;4/$.t7Y$.14o$-w6Q$/[4d$,H4+$/o3@$/y3A$,'6g$.86T$/n4=$-D6V$-556$0y5l$-i5j$/{56$.w4,$.^1n$-U6E$-e3/$-E6C$-A5)$/[5($.T7.$0-5k$.-2h$-$4e$-f3?$1>5Z$-x7q$/I3Q$-e5}$0F5Y$/03e$-25k$..45$+t7a$/n4[$,Y6V$-z33$.=4l$,'4Z$.e7.$/l5$$-g5&$-w5B$055Q$/T3A$,}6W$-T6R$0&5y$0#4@$.P3@$.g6e$,&6#$-m6e$
Scorpid Hunter|(2<4(%2^1($2_2S$112y$1i3$$2p1-$2;0v$2=0G$291t$1W2j$1z3d$122:$2'0L$1$2U$2,3f$2n20$1>3@$2p0y$2*17$102`$192G$1P3N$2i2i$1132$1h25$1R2_$2=2I$3*0v$1T32$2(3u$102k$1P2%$2%0A$1S2H$2_3t$1b2f$1e1u$1v2_$2w2z$370O$1r3w$1h3e$
Scorpid Reaver|(5/3k&5Z2z%6@3A%5}2=$6^38$6/1y$5N2H$5}3}$6^2y$6[3Q$6.24$613Q$6o2z$5d2F$6>2F$5F3S$6P3#$6I1w$5W3?$6M3p$6Z3l$5O3z$5k4+$5Q2i$6w3($6;3d$5X3/$6w39$6K3d$
Scorpid Tail Lasher|(0R2w%0p3@%1%3T%//2x$0J1'$/^1I$0R2A$0G2h$0u4`$0F18$1Q4y$2a4^$/K2*$/z1j$2M4:$0>3Q$.s1y$0H2E$/p2V$/n19$0F3t$1Q4;$083?$0%2V$050j$044q$/>2x$.e2g$0&1:$2b5W$2+60$0V4<$0W3x$0533$/N2Q$082c$1K5X$0F24$0j5G$2:6S$3'6U$1Q3v$/)1[$1f64$154p$2b6S$0%0q$0h49$1-4M$0x3t$1k4^$.r2E$/;2G$0(2%$2z6<$054,$1P5z$0S5&$0821$0<4_$
Scorpid Terror|(4T2-$5%3m$3h3U$5/2D$4X2G$572<$4$2V$5R1w$4M3Z$4o3u$5.3t$513j$3v2J$4^4$$5N1e$5H1r$
Scorpid Worker|(EJ2;)Dq2=(Ec1R(E@1@&E:2C&Ef1{&EP2K%E#2F%E[1G%E$24%ED2M%E:24%EP1E%DV29%Ep2.%Di2E$E)2=$EX24$El1u$E818$E(2.$DO1[$Eb1l$D;1l$DC1Z$F#1w$D;1v$
Scout Manslayer|GKA2o$
Scout Stronghand|GK)1P$
Scout Tharr|GKJ1A$
Screeching Harpy|F7599&6[9L%6s9J$
Screeching Roguefeather|F6{9@&7;9A&6Y9F%6n9K%7(95$
Screeching Windcaller|F6o9L&6V9L%6d9A$
Scryer|.W82K$
Sea Elemental|7;8F<$8wD($;,F^$:mEJ$;HF.$7{DE$7HDO$:wEX$;CEo$99Dd$;4FK$:[Dh$8@D>$6oDM$8jD($:aDY$99Cu$8{CY$:kEA$8)D=$;&F/$7/DM$8eD4$7HD=$7lDH$
Sea Spray|78kCj%8ND9%:bE3%:YDp$9&Cs$8{DF$:zFG$7DDE$8=D2$9EDV$:ZDa$9bDU$8vDV$8}Cj$6gDg$;IF&$;%Ey$7kD3$6uDb$8hD:$74Do$;GFb$78DE$7wD/$7bD;$93D%$8CDF$9DCr$;7F_$7OD;$;3F)$
Searing Hatchling|-:94?&9m4h%8S46%9P4G%8_4l%9-4w$8c4{$8=4;$:(43$:@4Q$9q3h$8D4G$9h4,$9L3#$9D4S$:@4c$9V3a$9g3v$:$3O$9C3X$9-4R$9Z48$8u4O$:(4C$8Z4U$9d3-$8e4&$:.4[$9#5'$
Searing Infernal|2JY6%)Jw5i&K=4s%Jt5x%L-52%Ky56$K557$K64C$L&5>$L/5H$Jl5m$Ki4}$LG50$K$5V$Kz5&$L/5X$L75L$LA5Y$Lc5X$L95>$K/5>$Ji5w$LY5Q$
Searing Roc|(-L5=',h6/&-G5U&,Y63$-n7-$-x7,$,&7,$-S5-$.W7[$-w6o$.&6w$
Searing Whelp|-9w4K%8G2{%8r4s%8B4F$9i3B$:&4<$8S4E$8}43$944R$:04,$8n5&$9`3T$8U4l$8v3}$9z3t$8J4=$:)3}$9h2l$:54s$9l4O$
Sen'jin Watcher|FDB/y%D20,%D./{%D=0+$
Sentinel Amarassan|HMGB?$
Sentinel Shaya|Fd#@S$
Sentinel Stillbough|Fc}E/$
Sentry Point Guard|F<_2=1
Serena Bloodfeather|FHh:2$
Servant of Arkkoroc|=P0+h$Nz+e$Qd,1$O')p$Q^+f$Ol,1$O(+E$Q9,Q$NV)H$Oe+h$QB,u$Nc)n$
Sethir the Ancient|Fg{CF$
Setis|H/qB;$
Severed Dreamer|AKa6*$
Severed Keeper|AKT6@$KU60$KV6L$
Severed Sleeper|AKL6G$Kl6N$Kb6V$
Shade of Ambermoon|A2=>}$
Shade of Elura|AXZ@K$
Shadethicket Bark Ripper|7Jq7o%ML7D$Nd6W$Mq7&$Lz5Z$Kz8O$L;4e$Kq5s$LG4p$Ki5Z$Jq8&$KX8_$K%8%$Lc5q$K+9$$Kg5l$K*7t$K/92$Lc5'$JY7p$
Shadethicket Moss Eater|7Nw;-'NQ;/%NQ;<%O%;@%Ns;;$Nq;K$Nj;D$NX;%$N_;>$Nj;8$Nd;)$
Shadethicket Oracle|7Jm7t$
Shadethicket Raincaller|7LG=4'LE=D%Kt=J%LV=>%LC=^%L>=K$LR=4$Kz=a$Ld=6$L7=i$Lg=F$L)=K$LH=O$L/=9$L9=T$
Shadethicket Stone Mover|7Jz7o&K)8,%K89&%Mb75%Ln5N$Lg7t$LH89$Lv7U$M,5{$JY7u$LZ8*$Mx5v$L/5m$M;5z$K290$ML5s$Lu5z$Jn7z$L94q$M47F$LB4h$Lj5@$LR5n$KG8o$
Shadethicket Wood Shaper|7L0=H%LY=8$L>=g$LT=P$L7=:$LI=%$LY=Y$LH=U$LG=0$
Shadow|(eKE($
Shadow Lord Fel'dan|FUa<>$
Shadow Sprite|2e5A/)e1@y&e'@w$
Shadowclaw|,Y1>p$
Shadowglen Sentinel|FeM?z)f=@:)f3@:%f.@O%f'@,$
Shadowhorn Stag|(Lt;d%M*<_%Lr<G%Nb:Z%N8:W%LD<P%M4;E$Lk::$LY<C$Lt:w$Lx;R$LH<g$Mp:J$Kz<j$L/;v$M/;)$Mx;-$K{<Z$Lp<;$LX;w$MN9?$Lg;E$M}9x$L-<A$L6<x$Mz:@$Nn:=$MD;i$N@:K$L%<%$Kn<2$M>;N$MZ9W$Mh9d$N%:V$N/9w$ML9W$M.;p$L>;k$Mr9w$N.9^$M$;?$N&9e$Np:K$LB<($N*;&$M,;5$Lu:d$L{:n$Mn:5$Mc9n$Lo;8$Li;i$LS;;$L7<:$M%<'$Lg<*$MY:9$LR<N$Ma:p$
Shadowprey Guardian|FAnFn*AHF^'AiFe%AnFa%AkF}%B%Fd%AYG)%AVFi%
Shadowshard Rumbler|7BqFN%C9FZ$C$F6$C(FH$BnF@$C3FO$BxFZ$
Shadowshard Smasher|7C1FV&BrFL%C%F8$C1FE$
Shahiar|3OB,%$
Shardtooth Bear|(YK2q%XN3@%YM6x%YL5r$Xn3z$Ya2$$YT2W$YQ5.$Yi2?$YM6c$Y^4+$Yw3N$Z24N$YN58$Yg4w$Y-3m$XG6}$XM3g$Z)3E$XX3F$Xk3K$X{43$Yi3V$Yj4U$Z(3n$Yr4_$Y^5/$XW3v$Xp61$YP6<$Z/3=$
Shardtooth Mauler|(ZB/@&XV1>%X6/c%Xe0O%Xb0w%Y@1J%Y21(%X>0J%YU1a%ZR/R$X:/2$X[2*$X#/B$[&0#$ZK0,$Zt03$[401$ZY/n$Xo0_$Y41@$ZY1`$Z:0O$Xq1A$Y+0s$Zu/C$WJ/[$Zv1Q$Y%1&$XU1c$YX1m$X<0Z$XT1M$Wo/h$ZC2Y$WQ/3$X:2$$YP1U$ZN0E$Z/1&$W^/S$XQ0R$X12/$[:/i$Xe10$ZO0^$
Sharptalon|(L/6R$
Shatterspear Drummer|F[=9f&
Shatterspear Troll|F[B9`9[s9Y,[f9R*[A9L%[R9>%[;9V$[O9O$
Sheza Wildmane|FCU=E$
Shi'alune|(X48T$
Shim'la|FLE0v$
Shore Strider|=;&F9%9YE($82DE$7xD;$;?FZ$7WDM$;3Et$94De$
Shylenai|FdaD8$
Silithid Creeper|(=Y7p%=h8C%=l79%=K8p$=_8k$=i9?$=B8U$=`95$=h7X$=Z8H$=V7V$=:95$=m9$$=E9,$=K96$=28P$=;8I$=F7m$=;8o$=+8o$=Y7H$=g8d$
Silithid Grub|(=E8e&=F9(&=38d&=_7L%=[7k%=a9,%=^8y%=e8L%=L7Y%=58I%=f94$
Silithid Harvester|Y=[9'$
Silithid Hive Drone|U4'4)*4+4i'4*4V'4+45%454'%4&3s%463u%3l4+%4K4.%3s3{$4(4E$4D4D$4C3u$4?4.$3s4;$
Silithid Invader|U4/4[&4#4X$4(4E$
Silithid Protector|(=38B$
Silithid Ravager|,4E45$
Silithid Searcher|U4*3j$4C4%$4<4=$4L4<$4=3k$
Silithid Swarmer|(=N9*&=_7<%=N7M%=18A%=k8h$=<9'$=[93$=i9-$=/8n$=i8u$=T8u$=A7U$=d8Q$=U9=$=o9E$=q8K$=[7d$=^7O$=g7F$=M7f$=290$=@9?$==8X$
Silithus Dust Turnin Quest Doodad|U27Aw$
Silithus Dust Turnin Quest Doodad Horde|U1$@1$
Silverwing Elite|GJY8e+Jh8Y)
Silverwing Sentinel|FKW8('KW89'
Silverwing Warrior|FKX8:'Kh8=$KZ8%$
Singed Basilisk|(HTBa$HoCB$H[C0$HaB6$HqB6$
Sister Hatelash|HD[>Q$
Sister Rathtalon|HH39v$
Sister Riven|HHDC+$HKB/$
Skarr the Unbreakable|H<%A'$
Skeletal Mount|A2A3M$
Slimeshell Makrura|FAr2Y%A'36%Cx2n%AI2w$CA3/$D$2{$Cu2P$@T3)$Cn2W$@s30$@a30$CK3)$B'2W$D42W$Ct3&$B>2b$A_2f$D.2P$Ct2b$@P2z$Bz2h$AR2o$Ah2`$
Slitherblade Myrmidon|FEoEu&G:Ep%FEF4$F=F#$FhF4$FSEn$G/Ea$F3Ew$G/FD$EsEc$FvFT$F=EX$G6F3$FREY$F}Ek$F1F)$F_F<$
Slitherblade Naga|FE}E?&EMEN&EeE?%E{E,%EkEH%F4Dc$EjE,$EhEn$F+Da$EvEN$
Slitherblade Oracle|FFLE}$EuEl$G8FC$FwEa$G.FM$
Slitherblade Razortail|FG&F.%G.F<$FwFC$FKF,$
Slitherblade Sea Witch|FFsF-&F{FL%FnF=$FeFM$FyEX$G-EZ$FCES$G.F*$FFF-$G%F=$FeFB$
Slitherblade Sorceress|FElEl$F*E&$G7FL$EuF#$EaEG$FAE}$EAEI$
Slitherblade Tidehunter|FFJF4$G/F3$FtEi$G(E`$FpFC$G%FD$
Slitherblade Warrior|FEtEX&F,Et$EYEY$ETE=$EzEu$FPEk$G>FK$EdEt$F[Eb$
Sludge Beast|YIT5*$
Snagglespear|J>e<f$
Snarler|,:V=Y$
Snort the Heckler|,Fn9W$
Son of Arkkoroc|=OM,-$P7,w$R&+f$P/,S$Or,s$Q^,P$Pr,R$PN,P$
Son of Cenarius|FMYB;%MYB&%MfAu$MEB=$MnB7$
Soriid the Devourer|,/{6b$
Sorrow Wing|,KK@D$
Southsea Brigand|FB=3+(B[2w'A_3-'B'3#&BM3'$B.2t$Bg2y$Am3)$Bi3/$AK3A$AT3E$BU3/$
Southsea Cannoneer|FB%2w'AR3E'B83-&A^3*&A[3;$B/3/$Ba3($B[2o$B[3@$
Southsea Cutthroat|FBB3V(BY3f&B[3T&Az3Q&B73M%A`3i%Ap3h%Bh3R$BM3K$
Southsea Dock Worker|F/X.i7/V.{,/P.c$
Southsea Freebooter|F/s.K+0#/9&/l/D&/v/(&/O/2%/b.y%01/I%/[/C$/^/($/^/2$/[/L$
Southsea Pirate|F/Q/$)06/L'/k.u&0*/:&/h/)%/n/I%/g.k$/_/8$/S/A$/Q/7$/n/:$/v/2$
Southsea Privateer|FAb3g'B?3W&Aq3`%B.3N%BX3X%B>3K$BY3i$BN3R$A}3R$
Southsea Swashbuckler|F/v.Q//k.`*/c/4)/p.F&/T/)&
Sparkleshell Borer|(3o3c$4,2i$4H20$3l2S$4527$412N$
Sparkleshell Snapper|(6d2L(5+1n%4k3z%5_28%612$$5A3-$5@1m$4`3g$4^1e$5r21$5G2E$601o$5S3/$632<$6F2$$6x2r$6R2V$6h2t$572{$5d2i$5&2=$6C2=$
Sparkleshell Tortoise|(6`2N&6d2@%6p2W$5}3A$6W3Z$5t3t$5}3J$6S3H$5Q3`$5i4,$5^4+$6m3D$6D3`$6C37$6g3($623H$6d32$6T2<$6^3u$
Spell Eater|-W52N$Wu0S$Wk1H$X%17$W}1G$X'2'$Ws1e$X31_$X%1T$WK2*$WP1H$
Spellmaw|.X:1K$
Spiked Stegodon|)/u;G$0@<-$0c;h$
Spined Crawler|(P:A4%RBAG%PqAB$R.@c$PIA'$R,A:$RWAR$Qw@s$P@@x$R$@}$QD@N$R.Aq$Q*@z$Q;@W$R$A4$PN@X$R>Ak$PFA7$QwAZ$QZ@W$P.AB$P`AA$QJ@i$ROA;$Qd@P$R*@s$P8A($PyA*$QvA)$RLAH$R4@{$R*AK$P$A:$Qm@C$
Spirit of Gelk|BBxF:$
Spirit of Kolk|BB^F7$
Spirit of Magra|BB^EJ$
Spitelash Battlemaster|FM**P%N<+3%Lr+-%Mc*g%L}*Z$Lu*d$L{+#$Mh*Z$M`*>$M;*P$Mx*T$Ls+:$M`*t$M,++$Ls*v$
Spitelash Enchantress|FM'*I%MR*W%Mx*Z%N6+/$Mq*Q$Mg+%$ML*@$Lu+2$
Spitelash Myrmidon|FQ5-z%PJ-u%Q#-b%P2-t%QQ-W%Os.2%P-.<$Q'.B$Oe-f$OK-n$QK-y$P1-U$P{.7$Q,-t$Q(.P$Oi.@$Q#.&$P...$QZ-i$O3-U$OY.%$PO..$Pb-g$Pk-_$P}-n$PW.&$Pk-p$QL./$Of.L$Pb-R$P%.G$P>-x$OC-T$QB-^$Q(.c$P%-n$Ps..$O`-K$P<.@$PO-f$PW.s$Q^-S$PZ.^$Qd-w$Ox-g$Oo-o$PF.'$Pk.E$OO-a$Ov.?$P5-_$O;-K$Pb.h$QK-c$Pe./$Qe.3$QC.$$O8.($
Spitelash Screamer|FP^0G%Or/r%Ov1:$Or0B$Pv/l$PA/o$PZ0$$PX05$P40v$Pb0-$P>0/$PI0j$P,/h$Pk0{$PQ0-$Pz/Z$P=0r$On04$Q9/G$QF/*$Ox0b$
Spitelash Serpent Guard|FPL.g'Po.f&Oh/>%Px.o%Pb/:$Ox/J$Pu/7$Q&/9$OS.s$Pa.`$PG.}$PX/S$PL/9$Oi/)$P5/S$Pi/B$OU.A$Pz.}$Pl/V$Q7.b$Ol.z$PF/T$Q*.w$Pk/2$Oh._$P./I$PO/O$P8/E$Pl.v$Q9.q$P%/@$P//)$PW.p$P(.y$
Spitelash Siren|FPu-d&Pc.i&Q=-k%OV-s%PB/F%Po-q%Og-w$PY-^$PO/+$PH/2$Q1.w$PP.<$PW/3$Og.s$Oe.2$Pr/M$On/2$P&.:$Q^./$Pc.?$P}/A$OV.R$QS-K$PO/X$Pk.6$Qq.#$P@.g$PM.g$P6.7$Pb/[$P6.{$PX-o$P_/*$Pr.?$P>-U$P=/:$P6.'$Q;-W$OJ-L$QO.7$Q3.H$Q+/*$Ov-y$Pr/)$PW/d$QT-m$On.&$P4/4$OS.b$O<-^$P=/^$Q9/($P@/($QA.K$P&-_$PW.6$PG.6$QT.%$Pb/M$P@-h$
Spitelash Warrior|FP_0<$Pp/c$Ps0r$Pt/x$P=0e$P$10$O{/k$QU/2$Pk0#$P,0P$PL0t$Pu0P$Op0#$PQ0L$PF06$Oi0y$Oh/X$PY0U$P1/u$PG0}$P6/l$Pa1&$O_/R$Oe/g$PL0?$Ox0Q$Q</;$P#0*$
Splintertree Guard|FLq6l)P'@q'LB71'Lx6a&M/6k&K{7D&L}6p%M:6l%Le6o$
Splintertree Raider|FKT7Z&
Spot|(<+1*$
Sprite Darter|-9L@%&9B?r&9_?j&9P@S%9E@d%9[?Y%9w?w$9J?g$9U@6$9P?V$9r?f$9K@A$
Sprite Dragon|-<nDr%;ACJ$>PDa$<pDc$
Starving Blisterpaw|(1R3>%2P4g%1v6#$2P2r$2)6E$1R24$2P2F$1/30$2L4-$2a27$295n$1v4p$1M5I$1l2G$2.3d$2M1x$3%1($1W3#$2,4`$245&$1h2%$1y0Q$2,4k$2-1F$1{4;$1p6D$3018$2a4B$2@4p$1t1U$2q5X$1>32$1[30$2I2U$1[4+$0i2a$2<50$2b2w$2s4e$0w2F$1j6R$2A4S$1T1p$2D3u$0x2f$123c$2.4I$1x3u$2,6T$1^3t$1'3`$2M5P$1D2g$2/4/$2[2F$2;3e$2s1y$1a2S$2M21$
Starving Bonepaw|(FEBn(EMA((
Steamwheedle Bruiser|GJ@0i&
Steeljaw Snapper|(0:/)&3H05&2H0)%3:0'%12/y%2}0&%0`/x%2106%0v0(%3T0+$1A0$$26/{$0{/y$1z0+$0J/<$1S/w$2c0$$1*0/$0Y/B$3-0E$0b03$1I/w$0a/T$0K/N$2v0L$1t/x$0p05$0i0($2S0Z$2+0$$2U00$3303$
Steelsnap|(9W:R$
Stegodon|)0?;i$0-;W$0.<?$0a;G$0p<B$0q<d$0-;3$1*;G$0M;5$1&<R$19<B$0N;`$0N<>$
Stinglasher|U7a>9$
Stone Behemoth|7SO?Y%S[?f$
Stone Guardian|81j7O%2w9y$2o8*$2{9p$008($4)<A$
Stonearm|JFC9B$
Stonelash Flayer|(/S@h'0JBT&0IB{&0%@_%12>q%0<A0%0x>o%0@BK%0z@i%0[B.%/sBq%0rAu%0JB&%0}@K%0uAb$0/@j$/hAJ$0j>e$0fAg$05BV$0zAS$0PC4$0P>f$0&Bs$/yAI$0WA[$0q@`$04A9$11?-$0gA0$0>B6$07@}$/}@r$0a>k$/rAg$0=>U$0bBE$0IA[$0Q>u$0RBd$0cAr$0@Al$0=Bi$/eAT$0_BY$0H>N$0*B4$1,Aw$0}A-$0kB*$/n@c$0U>P$0sA:$1$?&$0d?#$14@=$0c@w$/^Bk$1(A[$0-BC$
Stonelash Pincer|(1eAZ'2PAm&1?AJ&1??M&1J?2&1tA&&1RAW%1e@+%37Az%3aB0%1O>f%2gC(%2{Au%1K@^%2uBt%1P?b%1K@)%2mAz%1NA/%1{Ae%2ZAe$1KAA$1ZAe$3@C8$1G?E$1s@B$3EA}$2%A4$2/@u$2gBT$3%Ah$1VA=$26AU$1q@g$32C)$1X>t$2=@r$1?A$$2`By$1C?%$2Y@u$2yC)$13Am$19@<$1I@=$20A&$1NAq$2_B`$2,@T$1vAF$1n?S$2tAX$1@@3$2*A<$17?$$1C@E$2jBj$2CB$$1l?x$1X@H$
Stonelash Scorpid|(4=?9&3M>x&2z>>&3i>j&4X?-%4#>{%3f?;%3hAX%3LA9%3F?V%4_?j%3p?E%3R=[%3Q>k$3^Av$4MAS$3[@#$3I>Z$4-?1$4c?B$4o?U$3PAp$2U>G$3s?5$38>0$2s?+$3bAk$3T?s$3mAj$4L>t$40An$2b?($4=@-$3/A=$3/@l$4&>_$4-?^$3,>b$3n?*$2X>l$3`>Y$4<?$$4%AV$4^>p$31>$$2Z>O$4b@C$2g?2$45AL$3k?y$3(@y$2q@x$3F=c$3&?6$4>A^$2l>c$31A4$48?E$3z?l$3'A2$
Storm Bay Oracle|FLV+c%LM+'%MP+8%MY)H%Lp-e$N2+H$Ln-u$Nl+W$LH+?$L^-D$LN,Q$Ma)4$N@+w$Nq+:$Mp)-$N')$$N-+#$Ni*l$NU+V$LR,d$M+)-$Nl+z$
Storm Bay Warrior|FSE($%T3(/$TG(1$Rh'i$T+'r$R,*T$RN(($Rh'y$Rc(I$Sm'h$Qp,z$QB)+$Qx,Z$R%'i$Tp,7$T:-v$Rz(C$T%'j$Rd(*$Ry(0$Tx(d$Tp,&$R?()$Tq*9$
Stormhide|(<U7O%<i7v%=.7z%<?7B$<C8J$;s8X$<v7[$<u8n$<'9$$<Z7j$<L7<$<;8.$<U8U$<x7L$<@8T$<$7>$;_7b$<S8s$;_7$$<I7X$<p8[$;=7r$<d7B$<d8B$<?6w$<R8h$<i7O$<H7I$;i8'$<Q7`$;d72$;q77$<77y$<G8e$;M7Z$<N6x$<$8[$;t8)$<t8R$
Stormscale Myrmidon|F[.;D'[3;T&^-;/&[A;c&[S;_&^:;/%[U;H%[=;+%[n;S%[N;9%[:;L$^*:z$^D;;$[:;>$[D;P$[g;I$[^;T$[g;c$
Stormscale Siren|FYu<&)Ya<))Yt;k(Ym;{$Z'<2$
Stormscale Sorceress|F[A;4&[U:o%[/;M%[j;_$[e;4$[O;f$^;;;$[_;H$[o;3$[4;<$[G:s$[G;#$[b;S$[L;X$^&:v$^3;/$[@;L$[J;I$[i:o$
Stormscale Warrior|F[j:v'[P:}'[m;-&[z:y%[N:l%[a;.$[H;.$[?:{$[^:i$
Stormscale Wave Rider|FYk<(*Y{<)&Yr;u%Y^<&$Z,<-$Yu;f$YZ<2$Z#;l$
Stormsnout|(Aw8X&A57C%AW8v%@@7{%@K7G%?f7)%Ar8I%BB8G%@&9<%B+7m%@47U%Af9>$AA8)$@v6h$A)8B$Au7z$@o7'$AY8V$AB7D$B48)$@b6D$@P61$AJ7m$Aw8;$@?8-$Aj8)$BO81$@.6E$@_71$A07c$B28p$@>7?$@57F$@=8F$@p8e$BL8[$A<7v$@/8:$@`7%$@N6>$@F8A$B+9+$@767$@y6t$@96D$B-8Z$@B7.$B592$BU8r$?w7-$@k76$@{7$$AQ81$A_7h$An7s$B>9=$@E69$B59$$
Strashaz Hydra|V>w0d%>_0e%>p0o%>c0r$>{0.$?(0c$>N0c$>[/k$>q0P$
Strashaz Myrmidon|G>{/k'>n/c&
Strashaz Serpent Guard|G?>0$%>{0$$?)0/$>t/w$>S/x$>k/o$
Strashaz Siren|G>d/j$?#/l$>m/b$>t0/$>U/{$>t0>$
Strashaz Sorceress|G?</z$>o/`$>R/l$
Strashaz Warrior|G?90'%>e/a$>X/z$>t/f$
Strider Clutchmother|,SB?q$
Strigid Hunter|(fJCB%g1C3$f?C?$g=CF$f<BG$ejBv$f=B1$eaC0$f6B8$ePC9$g+B/$e`C:$
Strigid Owl|(dAA%&d->w%dNAX%dFA+$db@N$eSB4$e9@#$e1?K$eIB.$ch@l$d5?K$e1?o$dFA;$da@@$dz?^$d9@G$cv?T$dbA=$cy@t$dz?)$d>@>$e(?C$dZ@{$d5?,$d[A4$cw?d$d(?k$dr?S$drA1$e/?^$ds?C$d*A9$
Strigid Screecher|(dxC,&b[A8&bdA+%c4Bf%e2C4%cb??%d(C8%bi@I$bqBe$cJ?R$cnC0$eABq$dhC=$bc@>$eGB[$bs@C$bzAq$cRBs$e9BM$b_BO$c[?R$bs@N$e3CE$bbBY$e,B_$boB0$bgB7$
Striped Dawnsaber|(e=E1$
Suffering Highborne|AXi2Y&Xo2;&Y>2O&Xv1a&Y)2r%Y)2<%XW2d%Y72F$Xn2E$Y52z$Xw1m$Xp2,$Y>2=$Y82_$Y/23$
Sulan Dunadaire|FND?r$
Sunscale Lashtail|(Dh68'FR7F%Fg6d%F^5c%GO6T%F:7P%F+7_$H?7c$E-6z$
Sunscale Screecher|(C48`&C85n&D24z&G>8n&C}4k%BY45%DM4T%C98q%Bl67%CX5=%HW63%He4^$F`3Y$Cc94$Hf4n$I-5Y$BV5F$B`6K$Bp42$Gr58$D_8z$HA4Z$H:6*$HH5X$H94p$EQ9j$H/5/$HE4-$IM5e$GN8^$Gc4N$B+3a$I'4N$CN5_$B(4+$B443$DS8}$Iw3/$B76&$B>4<$Bc4%$CX7'$FZ3w$G69d$E&9{$E996$I(4>$CH6n$BZ4^$Da8T$Gg4p$HE5B$D65e$B23t$DQ9E$HK4g$I05p$CR7/$D^5?$Bt4K$
Sunscale Scytheclaw|(@f4l)B66>'@r5#'AP3u%AB6V%Dw4.%B[8_%Is4G%@[5%%A.5#%B06I$IF44$B`84$BZ8,$Ab5.$H;8@$A/5D$BU8J$IP4j$AA5H$H182$Ia4`$An62$Gt8f$AH4)$DT3m$Bo8Z$A:64$Bh7s$HY7b$H+94$AU78$B@7%$Dx3s$Ar6N$B#5-$Db3y$AY6Q$E84*$Bg8l$I}5F$F2:/$H68v$IF4'$B,7V$AX5l$B#7R$B/6}$Ag7E$B=7b$Em:Z$I_45$HB8U$AN4^$Ey:d$A;75$Hw7V$H^3v$I`4G$A06p$
Supervisor Fizsprocket|FAQ:@$
Supervisor Lugwizzle|FIJ58$
Surf Crawler|(B@.s&I//B&I@/G%Bw/6%Cj-{%D'.@%DX.M%D&.}$D8.w$Hw/H$Cj.5$Df-m$DN-e$A}.c$Cc/+$CS/+$BT.B$CZ-n$D*.P$Ir/:$D'-n$B^.[$CH/3$Bs-z$CP/K$BG/B$Be.m$C{/*$C$/U$Ao.u$B=.Z$DD.[$Cx.p$DH.j$D2.V$B6.d$DB.J$BN.P$B//-$CO.{$Hl/U$C(/D$Dh.6$D$.'$BV/+$Cb.N$Cg.i$D8-g$Al.c$C</_$
Surf Glider|()b3>')a1}')A2_&*d1V&)T2E&):3/&)a3U&)b26&+01I&)T2y&*Q1N&)l3j&.B/E%-X0O%*31V%)L3<%)'2c%**1f%-G0e%)_3+%*C3y%*d1B%.V/O%*%3h%.*01%*$3N%)03$%)q3W$*;3}$.A0#$)B2}$.a/F$.`/9$-q0`$)p1u$)x2#$-d0X$)<2K$-D0Y$.>08$-f0I$*a3d$-g0i$-90`$*?3e$)`3l$-g0>$)32T$*'4#$)=2r$.L/;$.*0P$)-2q$-x0J$-V0D$)V2g$)42e$.-/p$.m/D$)L2t$
Swarm of bees|UG&5m'
Swift Blue Raptor|(D,0-$
Swift Brown Steed|(;V1P$
Swift Brown Wolf|(L^0j$
Swift Frostsaber|(e=E3$
Swift Gray Wolf|(L[0j$
Swift Mistsaber|(e<E2$
Swift Olive Raptor|(D,0-$
Swift Orange Raptor|(D*0-$
Swift Palomino|(;X1O$
Swift Stormsaber|(e=E2$
Swift Timber Wolf|(LZ0h$
Swift White Steed|(;V1M$
Swiftmane|*DU3i$
Swinegart Spearhide|HBH9c$
Swirling Vortex|75f3h$3c3l$6o3A$5=3+$6$2M$6L3q$
Swoop|(B3<t$@F;$$@b=T$@x=N$A$=g$B-<5$@v>`$A)<^$AZ;e$BB<:$B,;l$AA=U$AB;y$AO=[$AH<R$BA<{$B#<Z$Ae>?$?v;*$A#;H$Aq=U$@u=)$AJ<5$?*;D$Ai;y$AV>e$AC>Q$BA=<$A9;Q$Ai<U$@a;=$Al<9$AJ<d$?K;6$
Tah Winterhoof|FC2=p$
Tainted Ooze|UTm<2)T@<%(UO<3'Tb<*%U9;a%UO;Q%UH;m%Ul;w%Tr<'$UW;a$U>;s$UY;v$UO=)$UH<D$Ud;h$Ue;L$UO<y$
Takk the Leaper|*IN4;$
Taloned Swoop|(CT;D$Bw;A$CI<'$Do<`$Cj<:$D/<8$Dh=^$Dh<}$@.:($DI=$$C1;x$Bk<3$D(>?$DF<.$Ct<%$BZ;z$BV;c$Bv<E$?x:@$
Tamaro|FKg1=$
Taneel Darkwood|AKc62$
Tar Beast|73r8b%33:V%3z95$3(:Z$3K:L$3A9+$3C9>$3L9F$3A:B$3l95$3u9+$379#$
Tar Creeper|736:D%4#8g$3I95$3@:S$3995$3P:A$3u8n$3G9&$3&:O$3s9;$3O9?$
Tar Lord|73g9p%3g:4%4I:`%4B:o$44:H$4,:@$3v:B$3}:J$3Z:)$4<:R$3X:8$4*;-$4O:P$
Tar Lurker|740:y%4B:x%3o:+%4#;#$4=:f$4):Q$45:l$429p$4<:@$3d9z$3{:8$44:_$3t9i$
Tarkreu Shadowstalker|F5t4=$
Tarren Mill Peasant Specimen|F.N28'.U2-&.A2*%.d2G$
Taskmaster Whipfang|HIj>9$
Tazan|FBW3;$
Terrowulf Fleshripper|FOO:[(Oa:+&OX:X$Ou:1$O[:L$P.:3$P5:*$
Terrowulf Packlord|JOL:_$
Terrowulf Shadow Weaver|FOP:Y'O_:=$
The Evalcharr|,OE2,$
The Ongar|YUA;h$
The Rake|,D*<$$
The Razza|*;uA#$
The Rot|Y;%3@$
Theramore Combat Dummy|P<&13)
Theramore Deserter|F;D5q7;./h*;M5z&;>5j%;=6(%;;/r%;F6)$
Theramore Infiltrator|F>14{&>S5G%=$5S$>45S$>C5>$>'5Y$=C5S$>-5G$=751$>45-$>E5S$=G52$>%4^$
Theramore Marine|F@S3[2@l3e,@N3z*@m3R(@53D'@;3P&@b4)&A&3Q&@c3P%@G3o%A%3z%@63;$@k3q$@J3i$@@3b$A33W$A+3m$A,4,$A+3d$
Theramore Practicing Guard|F<&13%
Theramore Preserver|F@m3f&@S3Z&@U4&%@j3q$@c3R$@:3R$@J4%$@F3i$@53;$
Theramore Prisoner|F?Q5-'?H4z$?_5$$?U4t$
Theramore Sentry|F>>491=e4q&={4h%>>4O%
Thistle Bear|(Zv=o'Xs>8&YG?4&[9=N&Z?>)&Z2>2%Yz>_%Z$>%%Y%=n%Y[>q%[C>=%ZO>8%[8=t%Xi=u%YJ>l%[,=g$X8>Y$[+>B$Xc>>$YI=6$X2>d$W:>H$Zz>*$Ys>:$[I=<$Y3>o$Zm>#$WE>C$Z3=y$X}>9$X8>G$ZM>'$ZX=o$WD>8$W.>X$XA>R$Ya?#$ZM=r$Z}>9$[A=m$Y<>v$[E=[$XB?:$W@=o$X0?;$[.>*$Vd>&$Zo>;$YV?($Yo>n$Yq>X$Z[>'$W3>>$X}=W$WE=e$X}>b$[&=^$Xn>'$Y.=E$Z'>;$
Thistle Boar|(fi@.*fc?u(fM@c'fZ@7&fK?i&fq@&$fN@6$f`@W$g(@.$f=@j$fh@F$fE?w$fA@.$
Thistle Cub|(YK<h'
Thistlefur Avenger|FP'<^&Oo<l&Nm=_%Ok<F%P9<z%Of=A%O_<>%OO=X$O[=Y$OL=M$P6<l$O*=U$O3=M$
Thistlefur Den Watcher|FOu<&$P?<,$P9<%$P-<#$P'<0$
Thistlefur Pathfinder|FOl<E%PI<V$P<<s$OO<M$
Thistlefur Shaman|FOR=:(N}=d'Oh<w&P;<v&Ok<?&O{<Y&OO=X%Nr=g$Ov<P$OD=f$O2=p$O-=M$P5=+$
Thistlefur Totemic|FP';p(P<<9'P:<,&P0<?$P2<+$O}<+$PN<W$
Thistlefur Ursa|FP,<9&P<<1%P4;}$PB<@$PJ<F$P(;o$P*<)$PL<S$
Thistleshrub Dew Collector|7-E7B'-G7o%-X7o$,o7l$-#7b$,l7v$-17Y$-*7P$-&7A$,y7z$
Thistleshrub Rootshaper|7-H7X%-+7I$-<7<$-*7j$-98#$-07S$-;7k$,}7W$-27@$-f7c$
Thontek Rumblehoof|F?s<R$
Threggil|6e9A>$
Thunder Lizard|(Hm2K&Ha2@&H`2R%HS2R%H}2Q$
Thunderhawk Cloudscraper|(>}8T$?<8#$?U7V$?/7E$>88@$?M7&$
Thunderhawk Hatchling|(A?7{$A_7}$@z8A$Ae8;$@e7,$BD8h$B089$@s8f$@R76$A@7f$B&8^$@r6m$B:9-$@67L$
Thunderhead|(?:7>&>q8,%?[7P%>@86%?08q%?F7R%>j7a$?C7'$>>8I$?K8n$>=7j$?A8e$?-7O$?Z7#$@$7W$>z7Z$?G7i$>{8[$?*77$?B9.$>k7T$=x8#$>W7r$>}7s$?{7L$?M9'$>t8;$?M7F$>78=$>77s$?`73$?R94$>z8C$>*8D$>m8_$?[7B$?i7B$=o8:$?Q6x$?r7X$?68)$=o8'$?37t$>Z8H$
Thunderhead Consort|(R^*=%S*)W%S.(x$Ri*W$S[(n$Ri**$S8+=$M<+C$N%+w$RH*'$MY-p$S/)=$ML,M$MZ.6$S@)>$TJ*y$Mt+>$Sg(H$S1)a$N',B$Rz)?$RG)o$SB*&$M_-($N2..$SH+M$NU-_$NW-{$Mq.$$Rz*W$SH+#$NF,B$Sc+<$Rv*0$S**2$SC(u$Se*C$T'*E$MQ,2$ML-_$
Thunderhead Hippogryph|(PC1x%P_27%P<2?$PY1u$Py1w$OE1u$P%2+$PH2*$Pn2<$OY2)$P41Z$Pz2D$P62-$Og2+$PM1[$Pc2$$P,1l$Pb2P$PR2*$
Thunderhead Patriarch|(Rp)i$M:+X$S1+&$S>)H$NO,u$N&,d$S1)*$S)*s$Mg+t$SJ+<$Mo-[$N'-)$T,)U$Sv(`$SK(Y$S9*b$Rh*:$N6.'$M[,C$Mm-<$Nz-T$N#-L$M6,9$R{+%$Rx*6$S0*X$
Thunderhead Skystormer|(So-k'Sp+x&SC-I%SE,s%Rz-5%Sj,M%T'+}%R)-5%SW,d%ST-f%S`,2%Rw-F$SP,J$T=,v$T4,j$T?+z$T0-c$S[+n$RD-M$Sl+J$SN-p$Sm+b$T*,m$T-,0$T;+h$S(,z$Rp-=$Sg,?$S:-3$T%,J$RS-%$RW-4$S0-=$Sf+w$R}-T$T5,[$SC-t$ST,?$RH-+$S8-Y$SM,8$S7-f$S@,<$S6-&$S},e$ST,V$Su,-$T>,d$T$,W$S^+_$Su,@$
Thunderhead Stagwing|(M}/}%Mj/i%N)21%R?.6%N&0m%Rb.f$N&/l$N(1w$Q`/%$RV.9$RV.l$N&1'$Q_.k$Qy/*$R2.L$RB.C$RE.j$N%2<$SK.V$MT/D$MW/`$QJ/Q$S&.a$R,.p$N.1b$Mk/S$RK.($Mu09$N+0y$QU/K$Qg/;$Qh.n$RA-l$Qn/#$R2.;$QK/[$
Thundering Boulderkin|77#4R$6*4X$9D;E$9s;L$:(;_$6>54$8};*$9-;,$9j;:$:);+$744d$:-;5$674n$604>$
Thunderstomp|,<*7t$
Thunderstomp Stegodon|)0N;t$0e<M$
Tick|./D1+$
Tide Crawler|(Uw?M&V+?d&Zq>W%[A>K%VD?Z%V$?U$Z[>a$U[?f$[@>W$ZK>X$[f>@$[->P$[V>N$UQ?R$ZS>O$Z`>L$[3>Y$[[>E$['>X$Ue?Q$
Tidelord Rrurgaz|G>k/l$
Tideress|7L*;>$
Timber Riding Wolf|(L_0i$
Timberling|7cp@Q'cl@,'c1@6&cX@i%c=@%%ca@p%cW@%%cl@Y$cn@#$cv@4$cg?s$cD@/$cI?v$cv@D$cO?n$cf@{$
Timberling Bark Ripper|7cNA5%c#A8%c.Aw$c/Aj$c>A+$c2AV$cE@x$c1A6$cCAC$c&AH$
Timberling Mire Beast|7fmBe%fuB^%fVBa$fhBM$f`BS$g'BV$g6BV$
Timberling Trampler|7bvA/'f#Ba$fABM$fFBa$fMBj$f+Bi$f4BO$f$BM$f4Ba$
Timbermaw Den Watcher|FRh-d'S0.;&ST.2&RU/0%Se.a$Sy.L$
Timbermaw Mystic|FZL7y%[07j%Yu8$$
Timbermaw Pathfinder|FQ90-&Qg/V%R6/I$R=/A$QD01$R-/:$QR01$
Timbermaw Shaman|FSm.d(SW.+(S*.>'S6.D&Re-n%S`.?%Se.j$SK.-$S*.1$S9.-$Rb-d$RV/1$RV-h$SQ.7$Su.P$SW.d$
Timbermaw Totemic|FQ@0&%
Timbermaw Ursa|FSd.V'Rt-w'SI.='Ry.+%Rq-c%S5.3%Sp.?%R`-d%Sl.O$Ss.X$S[.h$SA.+$Su.H$S^.7$Sk.t$
Timbermaw Warder|FZK8#)Zz7i%ZF7h%Zp7o%ZB8/$Z:7T$Z(8#$Z28'$
Timbermaw Warrior|FQ@0(&QC/v&QR/j%R9/T%R)/S%QU/{$Q^/[$R?/D$QP01$
Timberweb Recluse|(Q#0;&P{0)&P{1-&Q*0}$Qi/B$Q^/B$R:.l$Qs/:$QV.g$RH.q$Qf//$R8.3$Ra.&$Qu.r$Q<0F$RL-u$R,/,$Ru.e$
Time Watcher|..W1K%.i1K%.:1t$.^1W$._1u$.S1v$.d1k$.61c$
Tinkerer Sniggles|FI,67$
Tortured Druid|A29>}'2$?3&2I>s%2<?5%1e>}$1e?2$1o?;$2,?#$1e>q$2,?D$2L>i$1}>u$
Tortured Sentinel|A29>x(1y>y(1u?1&2->q%2A>`%2-?8%2F>}$1g>k$2E?,$2$>l$1e?+$1v?D$2+?*$
Tosamina|FLA0d$
Toxic Horror|7Wp:U&X/:f&Wm:E%X7:>$X@:E$X3:H$X::U$
Trigore the Lasher|YDg7R$
Trok|FG%5p$
Troll Roof Stalker|GK91C%KC1L$
Turquoise Riding Raptor|(D-0.$
Twiggy Flathead|FAd1c$
Twilight Avenger|F2RAA)3:Ba(2`A4(2aAL&3RBN&49>U&0,C5&3GBd%00CN%/tCS%2yBa%2bA'%3/BW$3PBa$30Bg$38Bp$/mCB$0sBX$0=CG$4C>O$2NA0$2sA:$4U>O$2MAO$0$CG$/eC9$4;>h$
Twilight Disciple|FSP?8%S:?&%SX?/$SC?8$
Twilight Flamereaver|F4c>$+4[>6%4h=q$4[>=$4f>0$
Twilight Geolord|F3@BO)34Be(/oC2'2QA;'3JBC&2ZA,&0,CI&/{C(%/wCG%2rAE%2hA>%2ZA4$3FB`$2hAR$0.C1$3'Bf$0=CB$2XAU$2bAJ$3@Bp$
Twilight Keeper Exeter|F/sCX$
Twilight Keeper Havunth|F2kA1$
Twilight Keeper Mayna|F32BW$
Twilight Lord Everun|J/vCE$
Twilight Marauder|F4I?S%
Twilight Marauder Morna|G4F?O$
Twilight Master|F47>U&/{C7%01CD%4K>G$4G>Z$
Twilight Overlord|F40>_'4h>/'4T=}%4U>g%4I>M%43>R$4L>c$4@>b$4V>Z$4l=o$
Twilight Prophet|G0*CC$2XA;$
Twilight Runner|(MjBe&MuBH%M1Ad$M{Bf$M_BW$N(BZ$N(BJ$MZBm$MaAl$MrBW$MuBv$MfBu$
Twilight Stonecaller|F0%CC+3GBW+2`AA+
Twilight Thug|FSO?,(S??,&SK?:%Ye<%%Yn;o%SY?&$SQ>z$
Tyranis Malem|FE?C9$
U'cha|(4a8A$
Uhk'loc|,4`8>$
Un'Goro Gorilla|(4W8A&4I8Y%4K8=%438v$4E8p$4T8R$
Un'Goro Stomper|(4?8}%4E91$4B8H$4=8p$4R8X$4@89$
Un'Goro Thunderer|(4O8J%4E8A%4F8e%4R8<%4B8S$
Una Ji'ro|F[z9_$
Undead Ravager|A@;Al)@)As(@,B=&@dAi%@KAb%@.Af$?yAn$?xAz$@<BG$@pAo$@WAm$@-BU$@*B*$
Ur'dan|FUw<f$
Ursal the Mauler|FbIC5$
Ursius|([P03$
Ursol'lok|,NN51$
Uruson|JdF?#$
Uthil Mooncall|AKo6'$
Valdaron|FY0?9$
Vale Screecher|(7^A^$7zB)$8VB3$83Ay$
Varo'then's Ghost|ENT2i$
Vengeful Ancient|;HOB}$
Venomhide Ravasaur|(1p8&&2)8e%2-8I%2&7v%1m8E%2+8X$1n8u$1n83$2E8*$1B8*$197{$1R88$2<8Z$2%8x$2$8-$1[8@$
Venomous Cloud Serpent|(6g8(%9-9K$6Z81$9:9v$6c8F$8):+$7e99$6^63$6S6C$6n8Y$8t9+$
Venomtail Scorpid|(Il1n&IW2,&Iz1l%JH0D%FY2f%Ir2U%Fw3#%J00&%Is0t%IZ2a$Fg2q$Ix2,$IX1`$F:2s$IJ2N$FW2u$FU30$J4/q$JL08$Hl2{$IE2W$FE2y$Il2I$F_3&$HZ2w$Hx2s$E{3$$Im0#$JJ0%$I/2u$Iy29$Ii2+$F<3-$J*0D$H@3*$HS2o$F)2s$
Venture Co. Builder|FK/>?%K&>G$
Venture Co. Deforester|FI@<p(J&=y'J0>(%Ij>_%JB=?%J$>l%JT>9%If=<$IS>H$Ir<}$IW=p$Ia<{$JA=n$IL=w$Ia=h$IP=D$J:>?$Ig=K$I`>+$JI>>$Ip>1$J*>5$IH>($IV=_$
Venture Co. Drone|AIx5W%
Venture Co. Drudger|FII57,I`5B*IM5C'IA5,'IE4x'Ia4x'Ia54&IE5G%I95;%Ij5>%IS4p%I$6=%I,64%Hp6?%Ie5'$I;5G$
Venture Co. Enforcer|FJH45*JC4))JE3Z'J=3k&JE3t%J%3V%J33U%JS4;$J.3o$J%3h$
Venture Co. Engineer|FK4>>&K%>N$
Venture Co. Hireling|F?<;x+?6;{%?=<'$
Venture Co. Laborer|FA'<#(A>=@'A%;q%AF=>$A0;y$?:;x$
Venture Co. Logger|FJ$>%+Ic>G'Ij=V'J7>&&JR>'&Ij>k&Jg=>&I?<r&JZ>2%JB>9%IR>2%J7=k%J/=c%J'=.%Ib=v%Ip=K$JZ=u$Iq>s$Ia=5$Ib=C$Iz>z$Ik>.$J9=4$IV=M$IT==$JW>>$IU>$$IP=i$Iw>6$J.>0$Ik=)$Ib<j$Ia>a$JR>K$JH>,$J/=L$IM>>$
Venture Co. Lookout|FJ#5a&
Venture Co. Machine Smith|FK+>K%K,>:$
Venture Co. Mercenary|FIM5:*Ia54%I_5$$Ie5D$I?56$IZ5<$IH5&$IO4u$
Venture Co. Operator|FIn>P'JV=z&J3=:%IV<f%Ig<u%Jo=C%J%>)%J:=)%J'>a$Iy=t$IT='$I{>W$IZ=O$
Venture Co. Overseer|FJQ4:'JC46'JC4%'JF3[&J*3h&J,3[%J;3Y$JC3O$
Venture Co. Patroller|FJ$5a%
Venture Co. Peon|FHq6I)I(60(I(6<%Ho6<$Hg6)$
Venture Co. Supervisor|FAd:p,B,:w+At::)B?;3(A8:i(Az:X'Ae:Y'AL:D'AY:y%Ay:w%Aw:I%Ax:e%D3=w%BD:}%A%;#%DD=U%AC:V%A-:o$A^:e$Am:R$B2;3$
Venture Co. Taskmaster|FA@=='A(;x%A)<)$
Venture Co. Worker|FA$;%.A_:Z-B%:<,B$:^+Av:,+AX:k)AL:^)Aj:9)DD=V)AU:D)D3=x(B.:p(Ak:Z'Aq:I'A&:j'A<:a'B<:j'AQ:6&Ao:s&Aq:_%AZ:v%A.:t%AS;&%A);-$D,=n$D<>&$A7:i$AD:R$AF:A$B5;$$
Vicious Grell|2e4A>)e5AF%eIA@%eBA5$
Vile Familiar|FF;1q*Ev1Y)F+1o(Ez1L&FE1}&F81e%Ew1h%Ek1j%F,1Z%F&1d$Eu1B$F32$$FD1f$Ek1S$
Vile Ooze|UUo<X'U)<Y&U^<[%
Vile Sprite|FYL>)(Y?>%&YY>'%Ya=z%YN=x$YW=X$Y_=i$Yc=O$Yc=Y$
Vile Sting|*523x$
Violet Riding Raptor|(D(0.$
Voodoo Troll|FBw.@)CG.6&C8.-%Bz.P$CB.P$
Voriya|F[89a$
Vorlus Vilehoof|2c}A}$
Vyral the Vile|F4T>&$
Wailing Highborne|AVS>G(Va>2&VZ>M%VR>0%Vd>D$Vt>>$VZ><$
Wandering Barrens Giraffe|(AP8e$@A7M$@682$A@8u$AC7k$@Y6<$@67z$@{8k$@t6o$@r88$@>8C$@[6x$@26I$@;7&$@N7)$A[8:$B%7a$@:8X$B99-$BH98$B-8f$@n6K$A}8I$BG8&$@G6O$@-8[$Ae8F$?p75$A@8$$AH8}$Au83$?V6q$A:7W$@@77$@V7G$B=8k$B=82$
Wandering Forest Walker|7:`>p$9UBj$<hDh$8X>x$6/B-$
War Party Kodo|(5v4@&
Warden of Time|./C0(%.L10$.C1N$.=12$.41Y$.M1{$.31m$
Warleader Krazzilak|H2{5h$
Warlord Kolkanis|JCt16$
Warlord Krellian|FPW.i$
Warpwood Moss Flayer|7Xi91%Xl9C%XW8}%Xx9S%XJ9>%Xo9[%X@93$Y)9a$X[9`$X[9=$XT92$Xw9i$
Warpwood Shredder|7XL8{&XB9/%Xb91%Xs9?%XG9;$Xp90$XZ8w$
Warsong Grunt|FMP44(K%7&%MH4-$MJ4?$MR3u$M`4D$MG3x$K#6r$
Warsong Peon|FMJ4j)Lt5''M-4{'Md4l&MY4X&Ll4L%Mt4C%M@4n$M051$Mf4U$K%7)$MH5$$M[5.$Li4>$Lm4p$N'4J$J`7N$N+48$N64?$MA5-$Ji7;$Jk7.$K16s$
Warsong Shaman|FMJ3v+Jx7%'K$6r%MY45%K-6y$M44`$Mg4?$MH49$M;4:$
Warsong Shredder|PM_54$M+4z$L}4o$Ld4A$K$6w$Mc4[$
Warug's Bodyguard|FB#@F%
Washte Pawne|(;T9$$
Wastewander Assassin|F0X0o&1(1n%0j1O$1)0Q$0w1t$0q0V$0W0a$1S1M$0W1l$0w1W$
Wastewander Bandit|F1{0s&2`1M&1o1*$2W1e$1C0t$1Z0O$1K1)$1S0X$1f0o$
Wastewander Rogue|F0i0t&1T1I&1#0U&0a0f%0b1O%0f1l%0n1;%0w0z$0W0w$1919$1%1r$0{1W$
Wastewander Shadow Mage|F1916'0`1q&0^0V&1'0O&0d1I%1T1O%1J1K$0q0r$0{1k$0P0r$0z1u$0z1Z$1/1m$
Wastewander Thief|F1O0x*1g0s'2h1X'1}0m&2p1O%1O0V%1o1)%2h1k$
Wave Strider|=9^Db$7[DS$;9F#$82D6$
Wavethrasher|(S0(1$RX'{$SR'i$Rt'r$R-'q$S7(9$Rr([$Rc'a$RU'V$RV(T$R,'N$QZ,r$Ry'{$Rc(:$RO*u$R$'V$R5'G$Q^--$
Webwood Lurker|(dp@%'dJAB%cz>y%d3A*%d>>e%dhA;%d%?[$de@F$d>@.$dF@6$eWB%$d-?S$d+@{$cZA6$dV@%$dwAJ$ceAB$ce?.$d6?^$d5@%$cvA2$cnAJ$dO@.$eZB4$cw@{$dY>i$d/?,$cbA-$
Webwood Silkspinner|(e_Ba$enAu$f{Cm$g+C'$g&As$eUBO$ekAk$exB5$g$CV$g/D$$evBW$foA{$ffB>$g$Cz$efBU$enBN$
Webwood Spider|(gV@`+gP@L*g=@Y)g*@X'fq@X'gI@i&gB@L&fz@F&gc@_%gY@Q$gJ@W$g#@b$gc@h$
Webwood Venomfang|(b[B@%eIBy%c*B;$bz@z$bsAl$eOC7$bPB5$b_@x$c6B,$bj@z$dsBO$bxBC$eTCK$cK?F$c)@q$dAC)$bkAf$dDC5$bs?v$bsBi$cBB:$bvBZ$bs@.$d3C5$bj@5$bkBr$e(B[$c'@#$
Whirlwind Ripper|7C,A%$D3Ah$DyCm$E?D^$F*Br$EMB)$F)D?$ASEK$G&CY$DMD8$B7A-$ALD;$
Whirlwind Shredder|7A9B0%@=Cc$AqEu$@sF;$@)BW$@{B/$AKBD$@KBV$@qF*$A'B%$@TBq$@wEz$
Whirlwind Stormwalker|7D%DL$C6@1$CJDh$CRCI$BNDM$ClCA$CvDt$D;Dg$C3DW$D#C'$CcC/$BUDV$Fx@W$CNB0$CCD_$
White Kodo|(@'<n$
Wild Buck|(P(?/&OZ?r&Pt>%&PO?0&O^?:&P3?G%P[>+%Q/@5%OW?V%PO?t%P>>)%Ot?Y%QB>,%Oi@%$PV@($Qn>?$P,>@$Pj=}$R*>_$P>><$Ov>P$P2?8$Oq@/$OI?2$Q[>Q$Ph?X$OY?c$Q(?s$P%>7$Or?0$Qn>,$R+>G$P%?g$Oq>z$PP@5$Qh>7$R(>S$Qb=m$Pl=`$PK>3$Qr@*$R/>-$Qo>R$OS?'$PG@>$QO@&$Pi>K$P@?O$Pe=B$Q6>`$Pa@-$Oj>r$P^?($PZ?b$Pz=U$OX@%$Qv>I$Qu>4$Py>h$Q@@-$
Wild Grell|FYA=i)YG=Z'YR=P'Y==u&Y[=F%YN=g$Y5=n$YY=_$Yc=q$
Wildthorn Lurker|(Ng5R%LD4*%N[49$LT4?$LY3z$NU50$NH58$Ni3j$L@4<$NL5+$N83r$L}5E$Nh4*$N13f$Ns44$M+3w$Nu5*$NU3x$Mf3u$Mi58$Mx3R$N33Y$Lm3v$Md3X$
Wildthorn Stalker|(N`>}&NL?,&Md?c&JM8=&N/?r%ND=p%O=<.%ML?M%NB?G%N2>F%JX83%Ny;y%OT<P%K38V%NB?`%JG7;%Np@>%NX;p$O5=G$K&6i$P?<[$O'<1$JK8*$Mf>j$N$={$L(6f$MZ=h$OJ<>$ML??$Np=#$OP<b$NG=U$N:>$$MD=+$LS5}$MS>*$NV;b$MX?A$N&=e$Ko7V$Mv=g$JR7<$Nd;h$NY@&$P-=4$M`<{$MM?2$MO?`$Na?v$No@)$Mr?l$O(>X$KK7:$Mw>j$Kh63$K-8g$NQ?F$N,?b$N>;U$Mh=*$
Wildthorn Venomspitter|(Kk9G%L+9A%Mj8>%NM6w%K99L%NL7r%NA7i$N96j$L$9y$N_6y$NW6b$NH7V$Lv8'$Lt7s$M#8Z$Kz9X$L49O$KO9b$LQ9D$Kf9`$Ms75$KF9g$
William Dunadaire|FNE?r$
Wily Fey Dragon|-MVBY$
Windfury Harpy|FA[?,'>r:*&>s:R&>j:b%>z:0$AZ?:$>b:P$>n:@$>{9y$?*:8$>}:B$Af?;$Af>t$Am?2$AR>s$>c9y$?*:)$A[>l$
Windfury Matriarch|FE2<=&C0?7%CZ?-%CA??%E6>,%E$>9%Dl;h%Cn?H%DZ>P%C'?@%E7<H$DM;W$E.=x$Dn>J$C:?)$Dg>?$DN>`$E'>)$CJ?)$DS;a$C(?*$Dx=y$E4<,$CP?;$CS?K$Cd?J$CA?2$CZ?V$D_;h$B{?3$D3;_$CJ?D$E7=p$C8?L$CZ?D$C@>{$
Windfury Sorceress|FDs>6&CL?6&C1?O&C6?@&DY>H%E&<=%C_?P%CD?L%D8;V%DV;k%E7<9$CP?D$C_?_$Di>P$E0>&$Dy>'$E7=y$C[?;$D2;i$CQ?S$DF;U$D*;_$Db;r$C@?)$Cd?B$Cn?;$E0<$$E'=x$B{?;$DG>b$E1>8$Cc?2$DU>W$
Windfury Wind Witch|F>n9w&AY>y&AN>k%Ad?2$>z9r$Ae>k$AT?1$>b:k$>z:'$Am>r$>r:8$?*:1$>k:Q$?$:;$
Windshear Digger|FI.=17I9=(-I5=:&I$=7&I<<t&I1=#%H}=,%IB<l%IF=*$
Windshear Geomancer|FI?<z'I0=)$IF<s$I?<d$
Windshear Overlord|FI4=.'I;<y&I&=.%
Winterfall Den Watcher|FXt5$'Yq6z'Ym6F&Xk5/%Y%4d%Y$5)$Yz6u$Z)/n$Z1/S$Y{/f$Z1/C$Z1/f$Yj7-$Yb6T$Yz/C$Z(/8$
Winterfall Pathfinder|FZ)6k%Y%4t%Xg4_$Xn4T$Yr6g$Xw4g$Xo4p$Yt6;$Yj6*$Yz7%$Yi6;$Xy4M$Yi6T$Yj6o$Y&4T$Y#57$Ya6C$
Winterfall Runner|FZ+2C&Z08m$
Winterfall Shaman|FYx/O'Yv/`$YX.}$Ye/t$Z-/A$
Winterfall Ursa|FYd/s&Yk/A%Yi/Z%Y^/F%YX/g$YK/I$YF/S$Y`/6$YO/^$
Winterspring Owl|(XJ1u%[*0?%Z>0e%Z20A$Zg1y$ZP0<$Wi/b$Z42n$Yk0/$ZK/Q$X90<$Xt1/$Xv1K$Z?0K$Z61-$X,/Q$[./q$ZA2p$Z40l$Zd1C$WL/g$ZS/>$ZW13$Z?0#$YD1C$Yc1S$X^0G$Y60o$Z@1V$XR12$Z/1M$Wm/?$Ze15$Zs/z$Y{10$Zm1n$Zq13$Xo0A$Zm/R$Zp0+$Z,1d$
Winterspring Screecher|(VN0x&Vu0v&V`0p%^21/%^Y0z$V*0w$Vb0y$[31>$W;0M$W[0O$[w0f$VE0a$WA0U$V50E$[Z2%$VX0h$[#0M$[.1I$^}1U$^D1>$[w1H$^m0{$_111$[P0c$Ve1H$[q1;$[C1I$W:0p$[}2*$W?0y$WO0U$
Wiry Swoop|(?)<Q$>s>H$@K=s$?^>?$@->.$@%;x$@P>.$@%=o$>s>'$>s=<$?U=q$?;>;$?<=m$>s;h$?}>F$>.>m$?:>a$
Witchwing Ambusher|FGv:I$H+:Z$
Witchwing Harpy|FGx9e'GF9q&H=9V&GM9P%GH9E%Gk9`$H19`$GM9y$H:9D$GX9m$Gr9V$H)9V$H:9h$H39N$GX9`$Gu9q$
Witchwing Roguefeather|FGJ9t&Gt9j&H<9Y%GO9I%Ga9k%H/9r%GQ9j$GO9V$H*9i$G>9X$Gr9^$G>9k$
Witchwing Slayer|FH4:J(H[:E'H-9}'G}:P&Gg:?&Hj:8&HT:;%HO:N%HT:,%H*9q%Gq:%%I%:/%H&:d%H;:-%Hn9}%HD:<%Gz:'$H4:;$H*:1$Gk:1$I':;$G{:@$
Witchwing Windcaller|FHV:B'G{:P&Hg:9%Ge:=%HF:7%Hk:+%I*:;$HP:.$H}:1$H9:K$Gl:E$Hp:G$H(9c$H59j$
Withered Ancient|7P%9q&P29k$O49,$O79C$P,9<$
Withered Protector|7X@:l$
Withervine Creeper|7>O5X'?$4i&?>4y%?)5g$>Y57$>E5K$>?4y$?04r$>t5e$?D58$>z5J$?B5G$>X5'$>G5'$>l4n$>757$?F5Z$>`4u$?65P$>h5:$
Withervine Mire Beast|7>p5Y%>d5/$>j5G$>w4x$>i58$??5>$=x4{$>X4h$>O4_$
Withervine Rager|7>x5+%>v5P$>Y5G$>N4o$>c4d$?:5d$>K5A$>H4g$>j5&$
Woodpaw Alpha|F8A?1$8F>{$8>>3$8B>S$8[?s$8e@Q$8x@U$9#@F$8q@L$8T>i$8L?l$8I?B$
Woodpaw Brute|F:W?(':s?1&8Z>P&8{?S%:Z>}$:u>}$8T?;$8[?C$8e?;$8_?O$8_>:$8j?Q$
Woodpaw Mongrel|F:k?-'8Y>T';'?&'9)?e&:z?7%8e?G%8^?V%8T?F%8a>F$9)?T$8j>N$:r>t$
Woodpaw Mystic|F8<>}(8q@M(8M?e'8D?,&8H>S&8:?6%8O?w%8a?s%8F?@%8H@1%9$@E%8D>/%8C?c$8J?2$8y@T$8d@O$8V>g$8@?K$87>4$8@?w$8A><$8J>d$
Woodpaw Reaver|F8G?n&8D?:&8t@T&8C>P&8X?p&8:>L%8?>c%8P>h%8D>4$8f@N$8U?b$8f?v$8:?B$8L>z$8e@&$8O?}$8Z@5$8G>=$8S?1$8}@I$8h@;$8C?%$88?L$
Woodpaw Trapper|F:s?8(8l?R(8d>M':Y?1'9)?_%8_??%:d?:$8e?_$;,?1$8`>;$:u?)$8R>R$
Wooly Kodo|(;d8h&>=7r$
Wrathtail Myrmidon|FR:AZ&R,AO&R(Ab%RVAn$RFAm$RNAh$RGAR$R5B$$PF@{$
Wrathtail Priestess|FR5Av&ROA_&R5AN%QwAS$R%AK$ROAo$R+Af$R5Ai$R%AZ$R@AR$
Wrathtail Razortail|FPVAH&Q&A.%PSA0%PQAC$PW@}$Pe@y$PG@V$R>A($P{@}$
Wrathtail Sea Witch|FPq@z&Q%A=&POA:$P>@r$P_A&$PcAJ$Q0A)$R;AX$PP@o$
Wrathtail Sorceress|FQ`@J%R1@T%Qv@=$Pz@N$Q:@M$Pc@c$PP@d$QP@P$R,@d$Q3@r$Q)@@$PW@X$QQ@E$R,@6$Pj@k$
Wrathtail Wave Rider|FPt@?$Q*@s$PW@j$QS@O$QT@@$R%@6$Q@@?$Qo@H$R$@H$
Writhing Highborne|AVq>H(VB>H'VO>X'VG>:&V`>V%Vf>9%VE>c$
XT:4|PJP>>$
XT:9|PI}>T$
Xavaric|2XB<;$
Xavathras|2SL=E$
Xavian Betrayer|2Nh6#%
Xavian Felsworn|2O/5{%Nf6)%N^5l%Ns61$Nj5s$NX5z$
Xavian Hellcaller|2Ns6%'Nl5q$O06)$
Xavian Rogue|2Nq5}&Nb5u$Ng6-$O$5}$
Yarrog Baneshadow|FFA2#$
Yelnagi Blackarm|FGN0c$
Young Chimaera|(HfB3$HfC4$
Young Diemetradon|(3*8_%2n9.$3I8T$3W8.$4-8,$3A7s$3'8u$339F$3d89$
Young Moonkin|FXS>D%XV>4%X&>J%Wc>E$XL>N$WU>8$X:>@$Wb>R$XD>5$
Young Murk Thresher|(;L0S(:{0r';30f';70S';(0[&;e0S&;40r&:p1%&:y14%;`0H%;:0F%;I0a%;-15%;+0P$:y0i$;U0G$<-0`$<)06$;v0=$;q0Y$<506$<.0-$
Young Nightsaber|(er?s)eh@*&f*?b%f.?u%f0?R%f$?o$eb@>$ed@H$f=?v$ej@X$en@N$
Young Pridewing|(Jf<L$Ik<I$J=>l$Hp>X$I?>F$
Young Reef Crawler|(Z<>l&WL?q&W7?m$Y{?>$Z;?3$Z;>}$Wd?T$Z1?:$Z,?D$WR?`$Yw?L$W_?j$ZD?-$
Young Thistle Boar|(f(?j(f,@e'e}?y%f@@M%ec@'%e^@D%ef@S%ej@9%ev@j$f,@W$f$@q$em?n$em@b$f$@L$ew@6$
Young Venomhide Ravasaur|(0E8#$
Young Wavethrasher|(T$'{$Ts(R$TU(B$TS(T$TM(9$TU(d$TE'y$T3'{$TL(^$Tf,@$
Ysondre|0Os3E$
Zaladormu|..A1Y$
Zalazane|FBp.:$
Zaman|3OA+y$
Zazo|FK01C$
Zhevra Charger|(Ag7O%Il4`$H;8J$E&4.$Hp7^$H&8w$AQ7Y$A[5?$Bc8X$Ec:}$D^4#$AI6A$ES:.$A(6#$H#8F$B374$AC55$Hx4)$H@7{$AL3j$Ac6<$A{5/$F):[$HT8Q$B,7D$Ec:k$H/8S$AE6*$H?8p$Al5b$At5t$A95U$Bd8*$Dm4$$H<98$BE7_$Bs8d$Hf7V$Dh3I$BV7j$Ad58$F<:)$AE4z$DN3a$Dt4E$A^7,$B.6H$AM5W$Eu:X$B$6'$AS45$B(5'$Dy3l$HP8l$AI7?$AC4b$@v4K$
Zhevra Courser|(>[7a%?e7R%?=8[%?E7a$>b7x$?v7?$?97I$@%7H$>68M$>t8%$?38($?)7z$>y8L$?&7R$>.8($?S7E$=U7{$>P8'$?=83$?>7V$=k8#$>'88$?F7'$?T7*$>b8T$>k7q$?.7E$?J8v$?)8R$?+8.$
Zhevra Runner|(Cs76&Ct65%DR2i%Gc6:%Ev8&%G95&%Gh6I%Cn6O%Gl6.%G:4c%Di8Z%G}6D%EW8l%Ce7G%Fr3e%DC6=%Fm4-%F{59%Cj5g%G)4g%DH5.%FU99%DV5.$D:6Q$F78S$CR6;$DK2s$En8{$F+7k$Cg5X$Gs5y$G469$FV3j$Ed8b$Fy3u$G44D$GX6?$Ha6d$F*9.$DS6m$Ex9-$GR3O$Cd7b$Dv8v$D`8n$DB5l$Cq7K$EX7s$D,6B$Di2t$E988$EG8.$Ca66$G34V$ER9'$Fv4;$DM5E$Cl7'$Cm7j$Cs7A$
Zizzek|FCV3W$
Zora|W1SC-$
Zukk'ash Stinger|U7@>&%72>;$7T>u$7a>9$7F=x$7G>}$7=?+$77>x$7P>7$
Zukk'ash Tunneler|U7O>%'77>g&7Z>i&7'>@&7F?6&7M>u%77=o$7:>($74>5$7?>4$7>=v$7<?*$7=>u$7Q>6$7O=o$7Y>1$7E>$$
Zukk'ash Wasp|U7K>d%7W>k$7W>}$7G?1$7O>O$7P?)$7P>r$7a>L$7r>?$
Zukk'ash Worker|U7e>v%7s>M$7b?)$7[>Y$7j>k$7t>e$7}>F$7x>Y$7M>=$
Zuzubee|F4g2[$
]==]

BN.CREATURES[530] = [==[
"Count" Ungula|(3rd}$
"Creepjack"|F/.^W$
"Epic" Malone|F/-^V$
Aberrant Owlbeast|F%2-G&%Y-?%&.-^$%i-y$%w,k$%O-f$%F-1$%d-'$&$-C$%H-D$%U-M$%t,z$%j-j$%I,}$%6-3$%C-^$%p->$
Abjurist Belmara|A:4S.$
Aborius|81Rb9$
Abyssal Flamebringer|28TcF%8&cA%7uc@$7gcK$8ScR$8<cY$88c-$8&cK$8gcS$8_cX$7}cj$
Abyssal Flamewalker|2X%8Z&Wy8k%X29)%X+8k%Wq8u$Wx94$WQ94$Ws9C$X#8w$
Accursed Apparition|A)3Z4$
Action Jaxon|F?_U9$
Aeman Brightsong|F+ZX1$
Aether Ray|(9pcI&;4cD&;)bl&9{cY&:Abz%>p_D%?+_a%:)c0%?[_C%;xc:$:ebx$;Vc:$9Qc5$;fc*$>v_<$?1[Y$:Gc($;_b}$:rbs$?2_n$?Q_e$;#c`$9.c#$9<cN$?I_w$?N[$$?3ZU$?H_k$?P[1$?G[H$9@c^$?F`)$;McA$;&cJ$?;`&$?S_T$?/`-$
Aged Clefthoof|(+mfW$-ugJ$,RgI$,cg:$.jgv$0jfy$+ieR$,vg1$-Vg$$-4g7$/mg^$+_f%$0WfF$+reY$,+fz$
Agitated Orc Spirit|A-`gh).'gn)-fgr(-ng}'.#gf%-vgy$-tga$
Aimi|F,&[7$
Alandien|G(rMt$
Albert Quarksprocket|F/-[C$
Aldaron the Reckless|FLx;H$
Aldor Acolyte|F.t^[%
Aldor Anchorite|F/._@&.r^y%/@_&$/3_2$.e^;$/#_7$/2^u$
Aldor Gryphon Guard|G+IOB%
Aldor Marksman|F/%_$'.t_+&
Aldor Neophyte|F/%_$'.u_+&
Allerian Defender|F+ZX)&+_XB&+oX)%+fX>$+PX=$+jWu$+[Wf$
Allerian Horseman|F+ZXC$+sX)$
Allerian Peasant|F+QX3(+UX'$
Allerian Peasant Cosmetic|U+nX$%+^XF$+DX'$
Alliance Axeman|F&v)^&&a)^%&k)O%'>)H$
Alliance Halaani Guard|F/PeC(/_eN%/ne6%/BeM%/Oe,%/_e>$/SeM$
Alliance Logger|F&l)h%&Y)S%&w)F$'=)a$&q)M$
Alluvion|8(lVT$
Almaador|F.n^=$
Alorya|G(AP-$
Altaa|F(T,M$
Altar Defender|F+;Na-
Altar of Sha'tar Vindicator|V+DO$'+7O.&+>O7%+OO)$+ENh$
Amani Axe Thrower|FL'79&L06,&L763$LZ6;$Kr7E$Le64$K_69$L'7F$LY6J$L'5}$
Amani Berserker|FKy74&L@6B&L[6$$Ld67$M56x$Lr6`$Ki6D$LP6B$LK61$Kz7A$Ll6D$L/7-$Kc61$L)62$
Amani Shadowpriest|FL^6/'Ko62%Lk6K%K{7?$L;77$L85}$L(7-$L17@$L?6*$Ln6;$Kv6D$L'6p$L969$K[6E$
Ambassador Jerrikar|6*OP1$+JQ9$(5N7$(LT+$'CQc$
Ambassador Kelemar|FOx8,$
Amberpelt Clefthoof|(?E_G$?V_;$?<_g$?C_U$?U_M$?1_T$?C_z$?1_E$
Ambient Minion of Terokk|(/I^*&
Ammen Vale Guardian|F'v'3$
Amshesha Stilldark|F-J^T$
Anchorite Alendar|F4`Y*$
Anchorite Attendant|F/._?*
Anchorite Caalen|U)zNI$
Anchorite Nindumen|F//_;$
Ancient Draenei Spirit|A)oZlB*G[N&*V[N%
Ancient Orc Ancestor|U-oeU$-ifC$.tgk$..f>$.?gX$-4fs$-3fI$-Pg-$1Qd}$,je=$-[fp$1&dj$/Bft$-eg1$/Fg,$1+e4$.&gX$/Tfc$-Cg>$.fei$.(f&$/`gJ$.#eu$,pg;$/)g{$-<g#$,WeK$-jeu$1Ldr$,md{$-Gf>$-5gB$/vg#$-Gf.$,fg*$1Se0$-Zf-$-Gfo$-ffx$-Qe($
Anger Guard|2<?Z_&<VZP%<HZ`$<5ZW$<+ZV$<:ZI$
Angershade|AM78t&Lw8h&M'8z&M)8p$Lw8M$LF8v$Lh8X$Ly8V$LQ8y$MB8y$MN8v$L[8k$Le8p$
Ango'rosh Brute|F7Vfs%6wg,$7:g)$7If}$7:ft$71g6$7Wg6$79g@$
Ango'rosh Mauler|F8gfz'8gg6&8:g8%8sfp%94g#%9,g9%8vfY$9(fa$8$g:$8Yg($
Ango'rosh Ogre|F6{dI&69db&6ge@&6mdq&6Le#&6gdP&6rd<%6Xe.%7#eC%6`di%65e4%6ye+%6weR%6IeH%5be.%6NdN%63d{%6be:$6vdU$6Je=$6Gd5$6/dQ$6Ad?$6qd.$68eU$6%dp$6je/$6Cdi$5me*$5zdc$65dG$7&da$6_d0$6UdZ$
Ango'rosh Sentry|F7#fp'7Efb&7@fi$7ag;$6lg($7+g=$7Yfx$
Ango'rosh Shadowmage|F8ffp&8jg)%8ug+$
Ango'rosh Shaman|F5ne2&6qdS%6Sdf$6Bd{$6pdc$6geI$6{e;$6de9$6;eJ$68e7$6@e=$6oe%$6zdj$5}e#$68dp$
Ango'rosh Souleater|F9;fb&8dg$$9-fh$8Xg4$9%g@$98fp$9%fq$8tg=$8tfm$9*g+$8:g8$8lfg$8efr$
Ango'rosh Warlock|F7Vg0$7+g)$7Ag@$7.g:$6wg&$
Anok'suten|BJo81$
Apex|=<3T.$
Apexis Flayer|F?[[@$
Apprentice Veya|FNG9Z$
Ar'kelos|7:GS,$
Arakkoa Egg|U8sY}%9)Yq$8dYk$=5[l$=>^$$
Arazzius the Cruel|352V)$
Arcane Annihilator|8:kT_$<;Y)$;lWv$
Arcane Devourer|7IN:k(I[:T&I?:X&IJ:J%I4:Y$IJ:V$IL:a$Ib:h$IV:B$
Arcane Guardian|7N{8-$OR8N$O38,$P@8>$OV7U$
Arcane Patroller|7OW:7%Oq9^%O(:,%Ow9D%P09r$Ow:?$OF:,$On:/$O<9J$OQ9=$OS9U$Oi9=$OC9y$
Arcane Reaver|7J=6?-J;6Q%
Arcane Vortex|U=/W<&>*WO%;}W5%AOT3$=NSG$>`S1$?1XB$AsUn$<uY$$={Wq$=:TP$?JPl$=5Vn$<wRQ$;6Wz$;hVs$<AT+$?sPs$>lPs$@EQr$@+Ur$@bV&$@jUr$@+SA$;CTN$ATU($:BS1$@rU4$:VTF$=YUf$=;RF$;.S1$<lSS$={Qn$;KV9$@qU}$<wUy$=ERS$AWTR$B?Uz$;YUQ$=HR1$;IXa$=>W}$<.YE$>0Wf$>TR8$>{W@$=-Sz$@eT/$>+Uq$:ZT#$?(WG$=lW#$<@Ux$?nS&$>uQ=$@?W&$?dR,$=6TF$
Arcane Wraith|7Pt;h)Q+;h'Pu;U'Pa;e'Pf;M$Pk;V$
Arcano-Scorp|U*BO)&
Arch Mage Xintor|A0?TZ$
Archery Target|PX+9U&.=^4&X(9{&
Archimindy|(.P+,$
Arconus the Insatiable|U?ARl$
Area 52 Big Bruiser|G<eW/%
Area 52 Bruiser|G<hW;'<iW,&<GW0&<SW@&<UW.%<MW<$
Area 52 Death Machine|Q<OW8$<dW9$<VWD$<iWB$<qW1$
Arena Promoter|F(P+9%
Armored Gryphon Destroyer|(5QRH$2,R%$4rQ$$
Armored Wyvern Destroyer|(3}Ri(
Arras|F(#+M$
Arred|F)<+y$
Arrond|V(KP%$
Artifact Seeker|2;zUa%;dUo%;qUy%;mUa%;aUX$<$V;$<%Uu$;pV-$
Artificer Andren|F(i+@$
Artificer Drenin|F(j+@$
Arvoar the Rapacious|)%PM2$
Arzeth the Merciless|322ZF$
Asghar|A+KRU$
Ash'ari Crystal|VE{;$$HT:R$HG9{$Ey:F$
Ashkaz|F/MYB$
Ashtongue Deathsworn|F)IOm&)KOa%
Ashtongue Handler|F*zO{$*MO[$*IP/$*_P$$*sOg$*`Ok$*YOA$*bOO$
Ashtongue Shaman|F*TOq%*zOw%*yOg%*lP1$*HOR$*^O:$*MP7$*[P;$*YO^$*dOT$*jOG$*`OF$
Ashtongue Warrior|F+$On'*sP-&+&P3%*wOt$++OV$*iP=$+,O:$+,O0$*`OW$*mOr$
Ashtongue Worker|F*OOK2*OP5-*dO@+*[Ot**OO<'*JOU&*VOX&*ZP'&*[P6%*DP1%*fOH%*CO=%*ROg%+&Oz%*vOb%*uP#$
Aspect of Air|7)^,E()=,A').,8%)H,:$)G,M$)_,X$)8+}$)U,R$)3,-$)P,b$
Auchenai Death-Speaker|F*?YI(*O[E'*5YD%)b[<$*IYR$*7Y4$*CY:$){[a$*LYD$
Auchenai Doomsayer|F*8Y<(*<YO&*EY;$*JYV$*#[`$*LYI$)V[t$)V[6$*NY>$
Auchenai Initiate|F)^[C&*4[_&)Y[5%)g[l%)g[O$*&[p$)V[P$
Auchenai Warrior|F)M[d$
Audrid|F(L,*$
Aurosalia|FPK8U$
Avatar of Sathal|2/0hw$
Avruu|F0kXg$
Axxarien Hellcaller|2/Z,f'/H,f%/h,K%/R,Y$/n,*$/o,?$/n,4$/R,J$
Axxarien Shadowstalker|2/R,i&/[,T%/h,=%/[,u$/J,t$/f,i$/g,Y$/[,E$/g,,$
Axxarien Trickster|2/O,S'/_,W%/S,x%/t,C%/v,4$/g,K$
Ayit|F.lWi$
Azaloth|3)1Mp$
Bach'lor|)00gN$
Baelmon the Hound-Master|3:C^3$
Bahat|F+DSr$
Bana Wildmane|F4;TN$
Banro|G/VeL$
Banthar|)-Og2$
Barash the Den Mother|)%hMp$
Barbed Crawler|(+o)f(+t)6'+l)T'+O(c')_(;&&O,E&+g(h&+o(t&+y)U%*;'j%+H(A%+h)F%*J'n%*p'Y%+0'x%+w)G%*-'y%+9(#%&2,H%,')#%+''n%',,X%+z)g$+w)%$$g--$)z(1$&o,Y$%#,u$$U-x$&#,8$*@'y$%Y.H$,.)=$&A,>$+2(5$&@-2$)U(0$%H,%$$y-2$%6.G$+<(3$%l,@$&^-w$)u('$&N,{$&^-^$&:.?$$a-`$+G(L$*.(*$%r,T$*Z'b$*8('$+I(8$$g..$$_,j$*f'l$*v'h$%X,@$%L,H$
Barbscale Crocolisk|(>#Tz'=tTm&=zU.%>0U)%=pT{$
Barimoke Wildbeard|F(TRv$
Baron Sablemane's Blackwhelp|-=%_P$
Bash'ir Arcanist|F>j`<%>o`,%>[_f%>i_o%>[_X$>^_q$>V`%$>r_b$>}_x$>S`7$>z`)$>O_i$?*`$$>Y`?$
Bash'ir Raider|F>d_a&>^_T$>x`-$>x_s$>[`8$>X_t$>e`3$>m`&$>W`.$
Bash'ir Spell-Thief|F>r_[&>`_S%?(_z%>q_h$>d`,$>W_g$>m`8$>r_}$
Bat Rider Guard|V,DYB$4kTH$0Gcj$,dY'$47T?$4:[P$,LY3$+8T0$4NT%$47T`$0#cG$,kY9$+NT8$0RcA$0Mbn$,XYI$
Battle-Mage Dathric|A:9Ri$
Behemothon, King of the Colossi|V(&Pp$
Belanna|F(<Oy$
Bembil Knockhammer|F9M^K$
Bergrisst|GO$7w$
Big Bruiser|G.L[L%
Big Electromental Flavor|79Q^Z(9r^S$
Bildine|F)R,/$
Bill|F<_W)$
Bithrus|FOd8H$
Black Blood of Draenor|U%SN$(%eN%'%mN9'%@Mg'%XNY'%MMp&%UN8%%eMt%%dNO%%IN-%%mN%$%SNc$%BMz$%WMf$%aMX$
Black Hawkstrider|(N>7K$
Blackbeak|(2BXI$
Blackpaw Gnoll|FHB;,'HH:x&Hb:x%HR;/%Hn;'%H3:{%Gx:w%H9;3$He:k$HY;=$HR:t$HK;=$H/;4$H`;2$
Blackpaw Scavenger|FH3;+(H%:z(HM;.&Ha:t%HP;A%He;-$Hm:v$HZ;)$HH:n$HC;&$
Blackpaw Shaman|FHW;)'HK;#&Gz;$&Hg:z&HB;4%H[:q$H-;)$HU;@$
Blackscale|.=*c-$
Blacksilt Forager|F,#,8'+}+e&,-+A&+{,x&+v,L%,),$$,9-#$
Blacksilt Scout|F+z,4%+z+c%,)+C%,*,r$,@+;$+{,b$+v,L$+{,x$
Blacksilt Seer|F0Y,2(0`+q'0F,y&0E-9%0<,Y%0U,=$0r,>$0h-H$0d,a$0u-4$0F,h$0T,U$0j,i$0_,O$0p+y$0h,G$0`,l$08,q$
Blacksilt Shorestriker|F0a+c&0r-5%0t,o$0P,($0a,%$0H,s$0_,N$0b,0$0R,5$0W,l$0E-9$04,q$
Blacksilt Tidecaller|F,&,m'+{,5%,$,#%,*+M%+z+c$,9-#$
Blacksting|(3nbU$
Blacktalon the Savage|G1sWX$
Blackwhelp|-<A_`$
Blackwind Sabercat|()jWO&)tU[&(mWG&)fVC&(vUp&*%Uh&(_Uu&(<VQ&)(Un%(PUE%(6V3%),WD%)&U,%(wWL$(QW>$([W=$)+U^$(YWP$(}WB$);V($(TW$$(KVy$(BV`$(hUi$(kWU$)hUW$(2V>$)xUs$(LVm$(?V?$(<V$$)4Uy$(0V&$('U<$)rWA$(UW_$)*WY$)jUw$)eUn$)'US$(&V<$(dWL$(vWU$(XW2$(cWb$)$W2$)eUc$(qW*$
Blackwind Warp Chaser|()hVT%)pW@$([W7$(;Vq$(IW#$(?V+$)qV_$(RVy$(%UV$(AVR$
Blade of Argus|F.T+6%-(*Q%.S++$
Bladespine Basilisk|(<(cC$;_bk$
Bladespire Battlemage|G>[[q$=z[r$>([g$=b[W$>0^#$
Bladespire Brute|F;.aF&;ia4&;Va0&;Ran%:da>%:5a0%:r`f%:PaA%;^a=$;+`W$;S`Q$:ka{$;-`e$;5a0$;fa_$;:aX$:ra4$:}aA$;G`M$;D`c$:Val$;X`6$;*a3$;qaV$;;a<$
Bladespire Champion|F:Zau$:Uaa$;iaQ$;A`M$
Bladespire Chef|G>8[o$>G[a$>`[`$
Bladespire Cook|F;5ai$:ca<$;baK$;#a^$;Ya4$
Bladespire Crusher|F:d_.%:E^o$:P_%$:}^x$:D_*$:y^e$:y_'$:c_%$:Y^y$
Bladespire Enforcer|G>D[h(>O[^'=s[T&>W[s%>9^4%>J^1%>6^s%>*[U%>^[^$=d[U$>1[j$>8[Z$=l[a$>=^%$>M^B$>,[t$=y[o$>Y^1$>M^[$
Bladespire Mystic|F:>^y&:s^[%:X_)%:y^s$:`^o$:l^i$
Bladespire Raptor|(:lah%;E`8$:yaK$;^aO$;)aZ$:tax$:y`g$;O`N$;<`H$;Ra:$;/a7$;@aD$;HaV$
Bladespire Ravager|)>:[{&>J^2%>6^r%>+[i$>K^A$>N^`$
Bladespire Shaman|F:man%;1aw%;E`S%:Wau$:saX$;3aD$;8`Y$:}a>$;Ga2$;C`A$:caZ$;M`_$
Bladespire Sober Defender|G;fa5%;3a{%:Ka?%;Tar%
Bladewing Bloodletter|(9>`,&9#_z&:$`6%9^`9%9>_K$:B`C$:+_q$9p_V$:8`7$:O`D$9*__$:8_s$9I_V$9W_V$9B`=$9e`-$94_z$:1`0$:Y`A$9:_T$
Bleeding Hollow Clan Ruins Credit Marker|U*h_l$
Bleeding Hollow Dark Shaman|F0lR;%1TR6$1=RV$13RI$
Bleeding Hollow Grunt|F1@Rc)1ZRB'0kRl'0pRJ'1UR1'0_Rn&1LRQ&13Rk%1'Rn%1IRo%1+S9%1eRS%1;R-%1JR^$18Ru$1`R$$1RRf$
Bleeding Hollow Necrolyte|F0lR@'1ARm&1DR9&0lRY%17RX%1>Rv$1'R^$0pRm$13RE$1<RL$10RO$
Bleeding Hollow Orphan|F02c0%
Bleeding Hollow Peon|F1SRl(1%RW&1'S5&0bS4%1.RF%1LR=%1<R.%1>RZ%0[R2%1aRP$0`R<$0mSE$0jR.$0hS`$0{SI$1CS($0gRh$1GRJ$1=RM$
Bleeding Hollow Refugee|F0Uc)'0Ac+%0McS%0DcB%0:c=$
Bleeding Hollow Tormentor|F0xRC%0aRJ$1$S0$1;R,$1_RS$1cRH$0hR<$0^R[$1OR{$1IR.$1KRm$0kRR$
Bleeding Hollow Worg|(0^R^%0aRI%0{RG$0uR?$
Blistering Oozeling|U5,VV/4DVp-4LVX+4(Vk+4,VY(4gVb(5:Vc'4fVR'4NVe%4>V`%5.VK%5@Vf%45Vv%44V^$4qVO$
Blistering Rot|U5/VZ(4DVp(4(Vk'4LVX'5?Vf%4fVe%5.VL%4*VX%4eVT%5$VV$4=V`$4NVd$45Vv$4oVQ$44V^$
Blood Elf Bandit|F'G(m&'++,&*7*d&'K+D&'T*n%'@)d%'P*a$+<(f$'(+o$'e+}$+$(g$'F*f$&R+%$&^+.$*S(r$'q+u$*h(a$&N*u$+,(s$*Y(f$
Blood Elf Magister|FP&7E(O17W$
Blood Elf Pilgrim|F4ITF*
Blood Elf Scout|F'/&u,'=&o*':&_&'E&l%'.&g%
Blood Elf Warlock|FOn8&&
Blood Knight Stillblade|FOP7m$
Blood Watch Peacekeeper|F.H+'%
Bloodcursed Naga|F0p(R'.^(3&0B(Q&.b(J&0T(W&.D(:&0c(Y%.w(M%.U(`%14(e%1$(W%0>(Y$0j(e$.N(%$.c(a$.s(h$.E(*$1'(m$/5(R$.Y(%$//(C$/*([$0z(f$.Q(H$0s(m$
Bloodcursed Voyager|A0i('(0V(J'0U'{&1:(>%0&(K%0q'{$0j(2$
Bloodmaul Battle Worg|(<e_X%>#_0$<l_@$=>_L$>1_.$>:_7$=g_7$=D_@$=;^w$>._#$
Bloodmaul Brewmaster|F8R`S$<k_F$8:a9$>*_B$=6_O$8R`n$8O`_$=1^w$:G`d$9ca/$
Bloodmaul Brute|F8'a=$8&aH$8KaH$84a4$8Da.$8>aF$
Bloodmaul Dire Wolf|(89aK%8H`k%8o`_$8da/$8(aD$8``k$8z`V$8ta6$9;`z$9``s$81a0$94a2$
Bloodmaul Drudger|F7raT$7ra@$
Bloodmaul Geomancer|F8^`f%9*a&$8G`s$9ia#$9#a3$8Xa5$8T`U$8G`h$
Bloodmaul Lookout|F8W`S'
Bloodmaul Mauler|F=X_>%==_F%=2_P%>'^}%>0_6%=b_+%<r_:$=v_-$=G_$$>(_F$<o_P$=-_.$=E^p$
Bloodmaul Shaman|F8Ha7$
Bloodmaul Skirmisher|F9Y`j'8=`q&8b`[&8s`_&9/a:%:+`g%8e`s%8iah$8U`m$94`[$9aa0$9}a)$9Ga*$9ta/$9l`d$8da/$8naY$8jaN$:C`b$9(aX$:;`h$:S`g$9Ua.$9*`h$8D``$8i`f$
Bloodmaul Soothsayer|F=:_K$<n_C$=-^x$=D^{$
Bloodmaul Taskmaster|F<n_B$=B^z$=8_K$=.^v$
Bloodmaul Warlock|F=q_A&=}_H$=s_'$>>_5$=O^z$<m_W$<l_I$>+_C$<v_C$=z_3$=&_7$=*_J$
Bloodmyst Hatchling|(,X)V-,<*g*,O)b(,J*g(,z)9(,Y*e(,Y)F&,l)G&,e)I%,E)h%,h)6%,<)p%,a);$,8*Z$-*)>$,R*Y$,k*f$,y)F$,G*T$,V*u$,L*{$,5*Q$,k*V$,B*x$,6*u$,e*t$,t*b$,.*b$
Bloodmyst Tesla Coil|U.V.c%.L.m$.a.n$
Bloodscale Elemental|75j`D&5E`X%5Y`G%5b`8$5k`Y$5b`d$
Bloodscale Enchantress|F5Tea%5[ex%5<ek%5_f8%6.ev$5vee$5kem$61f6$5Bf+$5Pf<$
Bloodscale Overseer|F5M`q'5W`<'5a`L&5^`p&5ra%&5q`X%5N`a%6(a:%5>a%$5```$69a+$5f`?$5@`X$5La.$5r`s$6(a'$
Bloodscale Sentry|75gee$5/el$5EeT$65`a$5A`q$5e`t$5H`7$6*`g$66ec$5c`8$
Bloodscale Slavedriver|F5Sef)5He{'5Of/'6%f.'5Vez&5pey&5zem%6)ea%5feh%5Heo$5dev$5^e[$6%ez$5NfO$5lf4$5NeS$5le_$53eY$64eY$6+eT$52es$5cf,$64f#$5weQ$63en$5AeS$5keI$5deO$4vet$5.eg$
Bloodscale Wavecaller|F6.`{&5v`h%5B`Z%5V`_$5^`;$5Ya)$5Na#$5U`j$5l`a$64a-$
Bloodthirsty Marshfang|(2taj$4nan$3t`d$2raE$3[d$$3tcf$4qa,$3ub6$4#cA$3Ncv$3mb.$4)am$4@bW$4Na:$3[b0$4#ax$43`z$4gad$4D`F$4Daj$4raP$4E`g$39b,$4IaL$3?b6$3odJ$4La`$4qca$4T`i$3.b&$4/bi$3ccv$43`I$4yaD$4_d,$54`b$3Sb7$
Blue Flutterer|(,L*X$,`*h$-;)^$
Blue Hawkstrider|(N?7K$
Blue Wind Rider|(+MT:$
Bog Lord|<3aeZ%3Ceg%3Le=%3<ds%3[eA$3Yeh$
Bog Lurker|;1/[8$35bP$7DeT$
Bogflare Needler|(6/d*%6.ck%6*a>$6Jbs$5ld/$6;cn$6[c+$5zd.$64c7$6QbV$61aE$5/a3$6=c`$5-a#$6JbN$61cL$6>d&$63c)$6Ab($
Boglash|)2I[z$
Bogstrok Clacker|F4[g^,4qgY(4Ggd'4cgN&4BgP&4ngm&4SgL%5OfD$4Ugm$4{gk$
Bogstrok Crusher|F5ifv%5IfH$5[fy$6:f=$64f_$5rfv$5yfb$5_fE$6?fM$
Bogstrok Hatchling|F4_gZ94DgS.4pg^,4tgm,4Dgf*4Qg`(4hgQ'4zgY&4hgn&4SgJ&5RfB&4;gR%4`gF%4Ugn%
Bogstrok Razorclaw|F5lfu&5hfp$5vfU$
Bone Crawler|U+LYx$,3Z9$*SYa$+4YM$
Bonechewer Backbreaker|F+^Vz'+fVN&+cVe&+QVl%+mVf$+}V[$+fV=$+mVE$+hW0$+xV{$
Bonechewer Devastator|F+vVi&+VVv&+VVP%+yVN$+gVR$+oW0$+iV}$+QVh$+YVE$+lVo$+TV[$
Bonechewer Evoker|F39SS'3SSI&3RT>&38Sf%3OTb%3.TQ%3&Ti%41Tv%3RT/$3?SE$3YTD$3/SX$3TSp$3eRZ$3RSX$2}TF$3^Sf$36Sy$2lU4$3TSz$3&S?$2wU%$32T3$3VTk$3bT2$3[TZ$
Bonechewer Marauder|F+WVK'
Bonechewer Messenger|F+WVG$
Bonechewer Mutant|F42T{%32T)%2^Tz%3SSR$3TSo$3PTn$3cSa$3WSx$3UT`$2yS=$
Bonechewer Raider|F2`U7$3UT-$3RSY$35Sn$3&T?$3,T7$3QTW$2wTz$2}Tn$
Bonechewer Scavenger|F35S^(3WTb(4)Tx'3ZSo'3USU&39SJ&32T#&3_T>&3VT2&3iRZ&3*T0%3,TH%2hU-%3*Sv$3cTF$2rU$$3dRp$2{TN$32Sm$3*TQ$3YT#$3$Th$3dS^$3$SC$2aT}$
Bonelasher|(+g[^'+}Z.',%ZC&+FYx%,+Zk%+rZ0$*$Y)$*&YZ$*dY<$+QZ0$+T[E$+hYa$+C[W$*}Yd$*AYn$)vYV$+[[O$*kYa$+pZt$*vYY$+z[f$,1Z4$+WZD$+lZj$+KZ($*-Yd$*OZ'$,/Z?$,8Zw$*WY/$+M[N$+oZL$+UY{$+i[F$*vYB$+S[W$
Bonestripper Buzzard|(1PSv)1fSM(1PSJ(1NS['2&Ru'1:S{'1PSi&1VS<&1bS/&1tSA&21Rl%2(S&%10T-%1}S5%1`SC$1uRq$17T3$2$Ri$1sR}$1fS;$
Bonestripper Vulture|(30YM.3lXo+3lY**2rX.*3gXY)4jWn)2yX7'3XXa%3uY/$3dXv$3dXf$2iX;$2rXC$
Borgoth the Bloodletter|AEs:b$
Boss Grog'ak|F67dc$
Boulder'mok Brute|F>;c9'>+c9'>>c#%>Nc-%
Boulder'mok Chieftain|F>Cc=$
Boulder'mok Shaman|F>;c:&>Dbz$>)c-$>8b}$
Boulderfist Crusher|F,k`T&-X`D&-w_y&-#`U%-x_g%-7`7$,{`?$,``N$,X`A$-a`$$,g`G$-L`?$-C`7$
Boulderfist Hunter|F,Rb8',ZbA$,bb7$
Boulderfist Invader|F*R_i'*s_b&*Z_x&*j_o&*J_p$*Y__$*e_x$
Boulderfist Mage|F0aeS(.4cu(0Te^&1)eb&.;d5&1:el%..ce%.@cm%.8d($1(et$0yem$0ueZ$.BdI$
Boulderfist Mystic|F,m`_'-C`C%-D`/%-[`J%-i_t%,n`:%,a`;%,}`-%-L`7$-+`Z$-^`/$
Boulderfist Warrior|F1&ee'.<cs'.Ad8&0OeS%0oeZ%.HdJ%1;eq%1-ek$.2ca$.6d.$1,eu$.Nd=$.4ck$0ae^$
Braagor|F:EZ3$
Brend|FG37<$
Bristlelimb Furbolg|F'#+s('>+o%&{,/%&o+p$'0+b$
Bristlelimb Shaman|F,y)d'-,*:%,d)v%-&*)%,y)p$-,)x$,u*,$-;*1$->*<$,d*0$,l*9$,}*8$
Bristlelimb Ursa|F'(+{''2+k&'G+n%'>+g$''+c$&q+{$&h,%$&w+l$&p+_$
Bristlelimb Warrior|F-1*.',n)z&,y*5%-')v%-3*A$,e*($,j)g$,k*0$-$*?$-*)g$
Bristlelimb Windcaller|F'G+h&'6+f%&n,/%'7+x%&o+U$'6+V$'$+e$',+p$&d+z$&q+i$'&,&$
Bro'Gaz the Clanless|J,-aD$/AgY$0mgF$
Broken Miner|F)b+}*)N,#&)h,*$)B,$$
Broken Refugee|F.T[X'/:[K$.t[B$.s[Z$
Broken Skeleton|A)kY.'*HXt'*gYS%*mY2%)UY3%)>Z`%*QY%$)yY7$){YG$*wYQ$)lYG$)`Y<$)oXy$*lYF$*0YO$+7Yt$)&Z_$)>[-$*/Y&$*ZXw$)KZT$)1[<$*KY0$)QYA$)pYT$)4ZS$)xY'$(xZ{$)rY?$)0Zh$*)Xw$*7Xt$
Bron Goldhammer|F(SRx$
Brother Daniels|F3#OR$
Brown Bear|(,X*L&-;)Q&-F*C%-8)d%-<*P$,z)M$,>){$,Q)x$,9*3$,=*Q$-?*)$,z*^$-J*.$-=)G$-S*:$-;)v$-*)X$,X)r$
Brown Elekk|((i*s$
Brutallus|5Vh8X$
Budd's Bodyguard|GGG6`*GA6i&G@7-&G371&GS6b%GB6v%G:6Z$GA7=$G87@$
Buddy|(37fD$
Bull Elekk|(-Sdx'-=e8%-:do%-0dg%-+e%%-Ve4%,}dg$-fe)$-#dr$-Je1$-_dg$-Mdj$-;dY$-Dd^$-Sda$
Cabal Abjurist|F+V^,)+w^('+d[y%+y^=%+m^<$+_^9$
Cabal Agent|F)_Zl%
Cabal Initiate|F+1Zm)+3Zy$+3ZS$
Cabal Interrogator|F,4^4$
Cabal Skirmisher|F+t^.)+I[%',3^0'+8[('+g[k'+KZ['+8Z`%+5ZO%++ZX%+v[{$,%^)$+k^'$+x^=$+R[#$+k^4$+=Zl$+T^#$+BZQ$
Cabal Spell-weaver|F+*Zo'+)[#%+>ZM%+,Zb$+;Zy$+7ZX$
Cabal Tomb-Raider|F+y[}',=^0&+w^;%+h[z$+f^-$
Cansis|F:4Z?$
Caoileann|F9ub#$
Captain Arathyn|F<[X%$
Captain Bo'kar|F7Cfa$
Captain Dranarus|F.l[p$
Captain Krosh|F7$fo$
Captain Tyralius|F?2St$
Captain Zovax|F?jS=$
Captive Child|F,q^(),d^4'-'^-%,m^A%
Captured Halaani Blood Knight|F,Hc2*
Captured Halaani Vindicator|F0Eci'
Captured Water Spirit|7,@P8(
Caravan Defender|U,)[+'+v[4&,3[?%+z['$+{[?$,3[5$
Cataclysm Overseer|3,1S%$,5S7$,9Re$,BR[$,OT/$,9Si$,WT)$,1SU$
Catlord Corpse|FG97(&G17?$G<7>$
Cavern Crawler|(76_{(7+_p'8,_x&6m_k&7r_r&7ebR&7NbW&7W_p&7obB&7%_z%7G_p%87b0%7}b8%88`$$6s_g$7f_h$8%`'$7u_}$7<bh$7J_y$
Cenarion Sparrowhawk|(*)Vy$
Cendrii|G/`eG$
Chaddo|F2bcz$
Chakaa|F)4,3$
Champion Vranesh|FO}7P$
Chancellor Bloodleaf|G';PM$
Cheneta|FOw8-$
Chief Engineer Lorthander|J?[X.$<UR{$:tT}$
Chief Thunder-Skins|GO$7x$
Chieftain Mummaki|F7#f<$
Chieftain Oomooroo|F+%)K$
Chieftain Zul'Marosh|FK{7:$
Cho'war the Pillager|G2cgv$
Chubis|F<eW+$
Clefthoof|(-Og2G,`e0G,pdYG,,dZ<,ddm3,@aG&/;a/%/&al%,-bB%,gaK%-l`w%/>`u%-Qac%-DaL%,Za7%-``j$-h`d$-Ra:$.jaU$,Y`s$,Ab=$/u`_$/;bG$.va^$.0`s$,Xa)$-ub7$0+bQ$,u`{$.YaV$.wbt$/vbB$-=aD$/h`W$/2ax$-CbW$,8b&$/<ap$-[aB$.{av$,Oa4$,ta/$-x`Q$/^ap$-Kbs$,uaT$-2a:$.ca'$/*a[$-gbG$,ea&$-4a+$,Zaa$-$aI$/3`j$,.ay$-_aS$-Cbk$/[b&$.+a*$
Clefthoof Bull|(1He,&0vcb%/Bb{%/Ic4%0Gd-%,ddm$0sdn$/^bs$.lcJ$0-dW$,fb^$0qcV$0qd6$1*db$1pec$.ad,$,Zbi$1Be6$0qdF$/4cM$,`e0$,$d9$,ibq$.VcZ$09dJ$0Tdx$1*d}$1Ddz$/bbj$19di$1$ds$1od$$.dd6$,9bY$/`c.$1?dM$,@bc$+qbc$.Qch$,,dZ$,Hbs$16d&$0(cv$/TdK$.ic[$0*dF$,)dC$/ibb$1)d)$,pdY$+zbu$.?c_$
Cleric of Karabor|A)MNj*)^Nd()'Nu(*@Na')@Ne%*PN[%),N`%*9NY$)hNj$*[Nb$*QNq$*kNg$
Cobalt War Talbuk|(,=cK$0=cZ$
Cohlien Frostweaver|A:BRs$
Coilfang Emissary|J5v`e$3A`V$5(ew$2&_W$
Coilskar Cobra|(,,PC*+DQY',/Pd%+ZPM%,BPO%,:P$%,#Qh%,@P7%,UP@%,cPd%+gP_%+dQU%+xP<$
Coilskar Commander|F,(Ql$
Coilskar Defender|F+*Qg%+qQm%+dQa$+@Qh$+aQH$+8QP$+TQ^$
Coilskar Muckwatcher|F,SPY%,BPO$,SPC$,OP3$,4P&$,5PL$,)PY$+iPP$
Coilskar Myrmidon|F,4PG&+lPO&+jPc%,FPa%,-P'%,RP5%,4PO$,>PC$+aPG$+UPM$,%P:$+cPY$
Coilskar Screamer|F+pQg$
Coilskar Siren|F+PQf'+nQN%+uQg%+AQL$+MQN$+IQY$*{Qk$+eQ[$+aQj$
Coilskar Sorceress|F,IP^&,;PC%,NPF%+kPZ$+cPR$+WPS$,2P'$
Coilskar Waterkeeper|F+aQV$+FQb$+mQP$
Collapsing Voidwalker|21rQ7&1,Q&%1JP}%1JQ1$0_Q%$0sPs$1RQ:$1YPk$10Pr$1dPs$2+Q:$1ZPz$19Pz$1)Q1$1BPs$1eQ)$0pQ'$1dQ:$1lPz$1$Pn$0UPb$0sPf$1mQB$
Collidus the Warp-Watcher|6'YMm$(yQV$+MMf$
Commander Steele|F.y[u$
Congealed Void Horror|V>uSa$
Conjurer Luminrath|A:XRr$
Conjurer Tyren|FO:8N$
Consortium Assistant|F.y[F'
Consortium Claviger|F.4g1%.0g'$
Consortium Engineer|F+6Zh'
Consortium Gemcutter|F.6g&).1g9$.,g/$
Consortium Laborer|F+=Zl'
Consortium Nether Runner|F.5f}$
Consortium Overseer|F.-g,$
Contaminated Wildkin|F00*j%/b*n%/}+-%/^+3$/U*[$/S++$0=*o$/k+)$/G+#$
Cooling Infernal|2*1Rz%)xRo$
Corok the Mighty|=':PN$
Corrupted Stomper|7-x-+%.{-x$.)-Z$/1-h$-_-D$
Corrupted Treant|7-8,g'-F+W'-B+G&-a+x$-8+M$/2+O$,j+:$,0,X$-I,)$,G+k$._*_$,:,:$-r*p$
Cosmetic Silkwing|U8rZ;(8zZH$8iZC$9<ZE$9AZb$9TZc$8zZ+$8`Z9$9SZ&$9dZJ$
Cosmowrench Bruiser|G<MQq*<NR$%
Craghide Basilisk|(@1QY&>IQd%>lQ4%>_R*$@?RE$@HR@$?jQo$@8Qx$@GR,$>bQH$@IRN$>/R>$@%RV$>OR{$?hQM$>zQX$?{R4$>PQQ$>rQH$>GQv$>ARy$>FRL$>PSB$@IR[$>/Qk$@6RQ$?TQL$>4Ro$>9R_$
Cragskaar|=A?Tl$
Crash Bigbomb|F<BVx$
Crashing Wave-Spirit|72@b.'2YbL%2NbG$2BbN$2Ub?$24ax$2Wba$2Lb'$2Ob6$2_bW$2Eax$2Fb@$
Crazed Colossus|=&{R&%'+RP$'=RJ$&yQr$'1R4$'0RD$'3Rg$'SSF$
Crazed Dragonhawk|(MY7$&Lm<1&M,6U&M57)&L'<Q%KO7p%L}6@%Oy6B%M^6M%M}6K%Kq;j%NB;d%Mj6+%Kg7x%K?6_$KN8[$Mp6<$Ld;Y$N.:v$Pc7r$LJ;<$OC6'$LI78$K=8($NA;w$Lm:c$LK7n$N{5r$M;7H$M,:G$KE62$Kd6$$LJ8B$LW6h$M364$Mq7A$Pe7f$Lu:7$KF7j$M[5r$Mz:h$Px7e$K<6Q$N06[$Oh67$Q#7z$K68Q$KG:`$KD6@$KL7O$Q97y$Kd;o$Lr9P$LY;,$KR5{$M'6{$M=75$K<8=$N%8Z$M36g$
Crazed Murkblood Foreman|F%/MG$%5M1$
Crazed Murkblood Miner|F%=M5(%3MC(
Crazed Wildkin|F*z)@)*p)H'+')R'+2);'+>)=&+.)H$*o)X$
Crazed Wildkin Corpse|U*Y)b'
Crippler|E)HYL$*+Zy$+^Z;$*XXu$+S^C$
Cro Threadstrong|F.3[b$
Cruelfin|F,(+d$
Crust Burster|U4TSr$4)RM$6+Tj$0QSJ$4JU*$37RO$2pSK$3lSq$4{U_$1%Tr$1hR0$
Crystal Flayer|F8}^p%8U^*%8I^@%8i^_%8y^R%8r[^$8y[T$8Y^d$8c[h$9.^P$8f^?$8m[y$8Z[O$8j^n$8m[k$8[^T$8m[P$8e^4$8c[B$8m^I$9,^_$
Culuthas|3A;Sq$
Curzon|F(M,+$
Cuzi|F(p+d$
Cyber-Rage Forgelord|2ABV2'A4V)'A8UZ'ARUx&A?Uu%A'Uv%AEUP$AZV5$A=UI$A3Um$
Cymbre Starsong|F<Q^L$
Daestra|FNx99$
Daga Ramba|F:Z`%$
Daggerfen Assassin|F7Hf?'7Jeu'74f/&7Tf?$7'f3$7@eR$76e}$7-eo$
Daggerfen Muckdweller|F7+e}&7?f%&7#f2&7Qf+&7AfE%7If9%6zf#$75ew$7IfN$7Cea$7Xeu$7?f7$7PfF$7-fB$77f>$7JeW$7Oel$7.em$7@ek$
Daggerfen Servant|F6{f9'
Daggermaw Blackhide|(:3`x%<b_q$;k`>$<=`($:k`t$;N`t$;k`P$<#_{$
Daggermaw Lashtail|(9A[L$;)^#$:u^A$;*^C$;/^6$:x[a$;A^.$;B[Q$9L[O$:I[b$95[5$:d[V$;F^%$;K[I$9{[W$
Dagz|25;T}$
Dalin Stouthammer|F(HR{$
Dampscale Basilisk|(/qZz%/}[.$0I[.$0V[0$0.ZK$/vZ8$0.[3$0?[3$0$ZA$/gZp$0c[8$
Dampscale Devourer|(,,WA'.;WN&./X%&.2WT%,GW>%-%WJ%,LVm%.1W=%.(Wj%,)WL$,dW8$,cU}$,pXg$.8Wl$+yWH$,eW'$,tXU$.8W4$-xWt$-(W=$,qV5$,6W,$,bVJ$,[Vz$,LX=$,KV[$-fW_$,VVk$,xU}$,lW>$
Dar'Khan Drathir|BFK:_$
Dark Conclave Harbinger|A([R&$
Dark Conclave Hawkeye|A+3RU%+1Ro%+YRt$+JRG$+TRW$+ARr$+JS6$+MRy$+6S7$+=S@$
Dark Conclave Ravenguard|A+;RO$+ES'$
Dark Conclave Ritualist|A(:R@&(1RA$
Dark Conclave Scorncrow|A(LR5'(iR'$(4Qx$(QQx$
Dark Conclave Shadowmancer|A+.S$&+3Ri%+=S2%+PRQ%+BRT$+ES%$+GS2$+DRJ$
Dark Conclave Talonite|A(=R1%(6Qs$(sR%$(JR=$(1R)$(XR;$(+Qv$
Dark Worg|(+Ta**,&aB(
Darkcrest Sentry|72T_K$3/`;$2r`R$28_V$1w__$2,_*$1f_0$2r`a$3&a($
Darkcrest Siren|F35`u&2v`l&2j`^$3E`j$2x`F$3J`M$2x`<$37`Q$2za$$
Darkcrest Slaver|F1c_^'23^{&2l_+%2B_E%2V_Z%1^_M%2F_O$1Z_,$2;_T$2-_X$25_a$1d_6$1t_`$
Darkcrest Sorceress|F2<_J'1`_6&2Z_X&22_)%2l_0%25_V$2(_K$2$_[$2N__$1n_i$2:^u$
Darkcrest Taskmaster|F3.`}'3$`k&3:`v%2i`[%3E`p%2z`P$2y`:$2o`s$39`G$3O`K$3X`[$3@`e$
Darkflame Infernal|2?[^R$?3^u$?K^H$?^^1$?B^l$?K^8$?T^($?3^Y$?T^u$?T^[$?;[q$?*_#$?B^Q$?1^5$?D^0$?[[z$
Darkspear Axe Thrower|G3DOp)
Darkspine Myrmidon|FW;8&&UN8.%W<7t$V{7x$V?7{$Uq7z$VP7h$V_7}$VS7q$Uq8,$V57v$W+7f$W_7x$Wy7z$W67f$Ws7d$VA7j$UY7z$W^7j$Vu7j$WR7v$Wt7S$Wn7w$UW8?$V$7s$X.7W$Ue7{$
Darkspine Siren|FWT7k$VL7{$Uc8+$X$7u$WJ7^$VJ7o$U_8=$X#7_$WU8%$Wj7`$Wg7{$W&7n$WX7W$Wv8#$Vi7s$Uy7z$WB8#$WJ8.$W-7z$UH88$W47l$
Darkwraith|AK[8{&KJ9<%Kx8q%K$9`$K,9N$LB8u$K>9D$Ki8o$L*8t$
Darnassian Archer|G3=Oo)
Darnassian Druid|FIv<W)Iq<H%J&<S$
Darnassian Huntress|FJ,<k'J$<v$In<G$I}<h$
Darnassian Scout|FMe:q$MZ;1$Mf;9$Mq;B$My;7$
Dash|F<sW4$
Daughter of Destiny|2>uW^$?PWj$?4WP$?*Wr$
Dawnblade Blood Knight|FXS8m/X+9i+X29L(X=9f'XG9_'X)9t&X[9%&XI8t%Wv9e%XH9l$X<8M$XD8j$X793$XL9,$X<9($X:8a$
Dawnblade Hawkrider|FXG9%&X69*%XL8d$
Dawnblade Marksman|FXJ8r)X)9x)X)9<(XH8S'XX8k'X09W&X%:%%XB8{%X`9%%X?91%X=9p%W{9r$X#9E$XS8P$XF9Z$XT9.$
Dawnblade Reservist|FYX8e+Yy8t+Ym8K+Yc8L%Yo8u%
Dawnblade Summoner|FXA9c,Wr9k)X19J(X@8p'XO8e'XR8t&Wv9^%X?9N%XM9j%X%9v%XP9&$X'9G$Ws9v$W}9l$X98v$X&9^$XL9T$XQ9_$X>9,$X79X$X[9)$X39c$X<8V$
Dawnstar Charger|(X+9r'
Dead Clefthoof|(,([8$
Dead Doomguard|2A>Sp'
Dealer Aljaan|F?tUD$
Dealer Digriz|F?oUM$
Dealer Malij|F?xUB$
Dealer Najeeb|F?bU6$
Dealer Rashaad|F?mUJ$
Dealer Sadaqat|F?pUN$
Dealer Senzik|F?}U<$
Dealer Tariq|F*'Zn$
Dealer Zijaad|F?nUE$
Dearny|V+QO/$
Death Ravager|(+A(a$
Death's Door Fel Cannon|P9R[u$:D^A$
Death's Door North Warp-Gate|(::^@$
Death's Door South Warp-Gate|(9`[q$
Death's Might|2:D^C'9z^1'9X^*%:1_*%:/_I%:J^0%:9^;$9G^+$:5_8$:=^+$9e[}$:D^e$
Death's Watch|2:-_N$:1^:$:G^V$:8_>$:A^x$9M^($
Deathcage Scryer|AJP9k%
Deathcage Sorcerer|AG+:@$H3:2$
Deathclaw|(0#,c$
Deathforge Guardian|F*FRV**KRf&*eR[&*KRG%)}Rv%*9Rp%*BS;%*;RY$*TRN$*bR3$*dRn$*uRX$*sRB$
Deathforge Imp|2*@Rj&*fRS$*QRf$*mR:$*cR4$*bRF$*@S@$
Deathforge Over-Smith|29(^+$9[^/$
Deathforge Smith|2*1S#(*.Rr$
Deathforge Summoner|F*TRo'*?Rj&*fRS$*mR:$*cR4$*bRF$*BSB$
Deathforge Technician|29,^')9D[$'9Q[L&9=^*%9?[3$9F[<$9,[l$
Deathforge Tinkerer|2*4S*%*AS8%*3Rq$*0Rz$
Deathforged Infernal|2*EU@9*8U44
Deatholme Acolyte|FGw<X*H+<R&Gs<L%H'<_$G}<K$H*<9$
Deatholme Darkmage|FHU:R'HG9z'
Deatholme Necromancer|FFG:`'Ez;%&Ey:E&Fw:b%Fv:q%FO;)%FA9v$FG:L$FK:t$
Deathshadow Acolyte|F/^jF%0-iz%/wjg%0/jD%
Deathshadow Archon|F0@j)&/XjW$/aj=$0(j#$0.jI$/ejb$/yja$
Deathshadow Hound|2/aj=$0=j,$0(j#$0.jI$/yja$
Deathshadow Overlord|G0(jE$/vj/$0(j#$/LjN$/qj9$
Deathshadow Spellbinder|F/xj<)/`j^'/Ujh'/^jF%0,jB%/ujd%0-j#%
Deathshadow Warlock|F0-j2(/yjL'/kj@'0$j(&/SjS%/kjh%
Deathskitter|)*WXb$
Deathtalon Spirit|A+o^D&+D^u%+Z^f%+}^G$+)^e$+)_.$+{^>$+X^V$+y^V$
Deathwhisperer|33kQ-$3WPy$37P}$3(Q+$39Q7$
Debilitated Mag'har Grunt|F5SW5'4vW0'5*WO'5)We%5:W5%5CWR$
Decrepit Clefthoof|()6Yt%)0Yj%)HYd$);YE$)TYH$)aYP$)/YT$)SY;$)%YZ$)<ZG$)NYu$)IYT$(pZ#$)TY^$)'Z#$)XYq$)=YO$)6Ya$
Defender Akee|F.C+%$
Defender Ashoon|F._+'$
Defender Auston|F.;+/$
Defender Haqi|F.H*p$
Defender Kadithuul|F.2+($
Defender Kaegan|F.b+5$
Defender Kajad|F.3+/$
Defender Katroi|F.;+/$
Defender Kranos|F.2+($
Defender Ursi|F._+'$
Defender Zaibach|F._*}$
Dekin|F)E,J$
Dela Runetotem|FOy8-$
Demon Hunter Initiate|F)#MT-)4MT&)GMq&)<Mm%):M{%(}Mn%)EMX%)KN+%(wM^$(yN$$)?N2$)2N2$
Demon Hunter Supplicant|F({N&;)2M}'(tMq%)-Mh%
Demos, Overseer of Hate|30Eh+$
Denath|F+UNy$
Deranged Helboar|25>UA'1IUU&1hU,%4(U4%3hV-%1VU#%4CU$%5OU1%3wT{%1OTu%0oU$%2*UC%1:Uw%0XUJ$0bU>$3qTk$3sU/$5)Ud$2dT[$14U'$1ATN$1uU7$2iWt$4EUa$0yUL$2iV+$6(Tn$4oUQ$0lUL$4<U/$4[UQ$5fU($2#U1$1BU'$2+UZ$4OU.$5TU$$1DU7$0}U&$0PUO$2aTN$4jUZ$2iWZ$3kTc$5%US$1@TZ$3lT<$1LV*$2UTj$0PUC$3wTU$28VB$3iSq$1sU$$5}Tv$2_T>$2`U}$5DU($3jT($1mUu$
Deranged Owlbeast|F%z-L%%W-w$%B-y$&3-Q$%h-F$%u-,$%k-/$%.-;$%?-:$%T-,$%S-U$%h-V$%:-j$%U-h$
Deriz|F(T,L$
Detrafila|(+KT4$
Deynna|FOd8_$
Dimensius the All-Devouring|3?7RK$
Dire Raven|(=^b'%=Ec@%=TbI$=Ubk$=cb4$=uaz$=^c;$=Hb0$=RcH$=LbP$=Ub6$=Val$
Disciple of Sar'this|F--Z;$
Disembodied Exarch|A=lVm$=wW+$=wV{$=`VT$
Disembodied Protector|A=ZW0'>*Vl&=fW7$=XVW$=uWG$={W>$=oW<$=UVb$>$W'$=sVh$=zVu$=rV^$=`WF$=kVy$
Disembodied Vindicator|A=kW4&=bVU&=uW;%=uW+%=wVv%=`Vb%>2Vl$>(W1$=pWK$=fWI$>9Vz$=sV_$>3W0$=fW$$=SW-$
Disobedient Dragonmaw Peon|F%rN9&%4Lw&%JN,%$wM;%%`N0%%'MZ%$}MJ%%fN=$%ZLn$&'MD$%qMY$%qMI$&(M4$%1M*$%sL`$%tLM$%BN&$%wNF$%'NY$%VLI$%6Nc$%?M2$%rM0$%(M3$&#Ne$%/Ml$%;Mx$&4N7$%HNp$&0MS$&;N'$%&Mq$%7ME$%lNh$%4MR$%;NI$
Doba|F6sc[$
Doc|F<mW7$
Doctor Gutrick|A,MRY$
Doctor Maleficus|A,ET8$
Domesticated Felboar|2,)P@(,eP;'-$PH&,uP6%,oPN%,BPN%,[PO%,oP)%,ePn%,BQ/$,mOx$,bOq$,BP[$,fP`$,8PX$,XP[$-#P,$,EQ$$,WPr$,vPa$
Doom Lord Kazzak|56eS5$
Doomclaw|2=PT>$
Doomforge Attendant|2<?Z@%<PZ<%<LZW$<3ZK$<BZQ$
Doomforge Engineer|2<IZD'<7ZO$
Doomsayer Jurim|J,`[>$+yUo$.lXj$
Doomwalker|S)vMH$
Doomwhisperer|23jR)$4QQU$2JQp$2uQ}$4NQa$2jR'$
Dorgok|F>,_F$
Dr. Boom|F=:Vk$
Dr. Whitherlimb|EHV:T$HE9y$Ex;#$Ey:C$
Draaca Longtail|F=7`w$
Draenei Pilgrim|F*S[O&
Draenei Prisoner|F2GXU$
Draenei Survivor|F($&f$':&B$'S%r$(f&=$'I&-$(o%[$'p%n$)$%I$(A&_$'T&o$(O%w$'F&;$(:%?$(N&8$(v%j$'i%{$'j&^$'r&J$
Dragonmaw Ascendant|.&%Lo%%<M%$%6NC$%8My$&.MD$%iN.$%&Mi$%hLp$%nNh$
Dragonmaw Drake-Rider|F(:Mt%(+N<$'uN5$(8N1$((Mo$(MMj$(%N0$(BN'$
Dragonmaw Elite|F'uMs'(7N?%
Dragonmaw Enforcer|G%RNL)%FN<)%XN<%%FNU%
Dragonmaw Peon|F%rMK-%zLa*%bNe)%vM-)%_NL(%=Mo(&4MW'&,Mw'&0N6'%PNV'%qM=&%rM`&%BLj&%'MJ&%%N;&%PNn&%vN'&%?Ma&%wLM&%yN{&%eN'&%-Mc&%nNV&%.M/&%$NZ&%CL^&&(Ng&%2N4&%KLO&$zMo&%FNI&&-Nq&%0Ls&%5Ng&%5MJ&%mM4%%pNm%%:LN%&.Lj%$rM9%%tND%%/MU%&8MC%%;NN%%XLL%%IN}%&'M@%&*Mj%%HLx%%cLS%%uMr%&*MN%&>N'%%zN8%%cLi%%jN=%%WN,%&2M:%&%M0$%4Mn$
Dragonmaw Pitfighter|F%IN=,
Dragonmaw Shaman|F(#M_('sMu'(3MY%(#N$$(2N1$
Dragonmaw Skybreaker|F(NOO)*jNi(+ONC&(_OR%%mN8%*hNt$(BOQ$%zLQ$%rMS$%2MP$&)Nw$%MN/$%PLl$&*M<$%:MH$
Dragonmaw Subjugator|F(-N&%(.N:%'iM_$(=N8$(EMn$(-MO$'xMv$(CN0$'oMU$(KN*$
Dragonmaw Tower Controller|G%SNc$
Dragonmaw Transporter|F&WM-$'%Lv$
Dragonmaw Wrangler|F(6N++(3N@*(CNA&'xMo&'yMW%(GMx%(0NJ$(4M{$(AN0$(,N:$'tMg$(#N2$
Dread Tactician|335Q:$3kQ)$
Dreadbone Sentinel|AGh:1%H.:4%G2:D%H&:)%GA:>%GQ:5$G`:;$Gx:5$
Dreadbone Skeleton|AJ,9u&Iz:(%Iw9r$JO9p$J_9k$J?9s$JB9g$
Dreadcaller|24US7%2VRE%4cR_$2HRF$
Dreadfang Lurker|(-aYF%.)ZS%/)YI%-wYV$-V[%$.3Zm$.qYa$.<Z^$.tYH$-zYG$-NY&$-UZ8$.EZc$.RXE$.=Yc$.$Yd$0J[w$.6[)$-gY0$/#Y=$-nZa$.QYB$-sZx$-yZb$-[Z-$/pZ/$.2ZF$.rYU$
Dreadfang Widow|(+%XC&*rXP&+5XY&+DXA%*G_A%,<[{%+7X?%*YXO%)B`-%)4Xj%*>_9%)5Y$$)Z^I$)&[r$)6^N$)Y_i$+M^}$*sX,$*4XZ$(gY+$+4X2$*#XU$*'`:$)T`?$*rX;$,7^7$*1_z$)M`6$);_N$*S_C$*tXd$)}_{$(}^9$)s_`$*>XW$+F_-$)-^B$)aXc$,/Y>$+>_3$(oY8$)D_U$*'_M$):_r$*O^{$)X_U$*__3$*P`?$+;XK$(vXu$+#X1$*@_&$)6^5$)sXc$,.Ya$))^.$*lXD$*/_e$)_^S$)_`&$
Dreadwarden|2)>Om$)POc$
Dreadwing|-8Y^6$
Dreghood Brute|F2)Z>(2XZP'2YZ<'2=Z9&2hZ:%23ZR%2JZC%2gZ%%2@ZR%2XZe%2VZ/$
Dreghood Drudge|F2}`o(2K_?%2n`W%1X_8%23_#%2s`6%2Q_V%2@_G%2a_X%2#_V%21_`%1Z_c%3@`a%2p`C%1m_T%37`n%2q_*$3(`N$3(`/$1u_g$
Dreghood Geomancer|F2MZW%2iZR%
Drill Sergeant Bahduum|GXh97$
Drillmaster Zurok|G2gUK$
Droggam|F;4a}$
Drysc|F)5,3$
Dubu|(:EZ8$
Dullgrom Dredger|F9'[)'8`[4%94[&%8uZ}$9$Zh$8nZj$9$Z^$
Durn the Hungerer|G-dfo$
Duskwither Apprentice|FNQ6=&NY6Q$
Dusky|(/3_&$
Dust Howler|7-kbu%/1ah$0#bH$-MbO$/Q`V$.Ua_$.pbW$.{aW$-B`u$/'`q$.`a,$--bt$-J`d$.7`{$0Hb4$0/`W$-{`H$,ga;$-_bN$-`a<$,4b8$/UaT$-{`c$/cb.$/'b$$/Ka*$
Duumehi|F)C,0$
Dwarf Refugee|F.`[M&
Ebon Gryphon|((^Rp$
Eckert|F+gX&$
Eclipsion Archmage|F';Q[(''QP%'AQG%'0Q`$(HQ#$'TQV$'GQN$'NQ6$'XQI$($Q$$'0QF$(6Q0$'qQ>$'`Q_$
Eclipsion Blood Knight|F'gPc'
Eclipsion Bloodwarder|F',QH$'HQ:$'WQT$()Q*$'OQp$'_QE$
Eclipsion Cavalier|F'gPd''/PV''2PJ%'GP@%'%PM%(CP^%('PN$'UPJ$'sPK$'YP^$'=PZ$
Eclipsion Centurion|F'*Q[''BQB&'aQA&'+QD&'qQ/&(9Q'&'7QP%'OQo%'YQa%('Q3%'JQ7$'UQ?$'gQg$'WQT$'LQY$&yQi$':Qd$
Eclipsion Dragonhawk|('-Ql&'nQC&'`Q4%'JQv%'jQc%(&Pz%'mQP$&yQk$(0Pj$'bQN$(7Q2$',Q7$'_Qn$'RQb$(:Pq$'yQ7$&rQM$(+Pr$(*Q;$(7Pa$'pQ+$'OQ3$'6Q6$(8P}$'JQS$'5QH$'MQA$
Eclipsion Soldier|F'fPR1(+PL0'FPE/(@PM/(DPb-'nPb+'IPS*'TPf)'zPM''QPG&'EP9%'RPY%'GPg%(&Pb%(4PH$':PZ$
Eclipsion Spellbinder|F'QPJ)'_PU((:PH''FPE&'WPf%'mPM%'wPO%'{P`%'EP8$(HPf$(,PO$'GPg$
Edrem|F(&+M$
Egomis|F(},.$
Eiin|F.0[f$
Elder Brown Bear|(.5,(%0-,&$.h,m$/8,t$0V+V$05,0$/9,0$/[+v$/4,[$.v,L$0>,8$/u,e$0K+g$.T,H$.z,8$/),s$/n+k$.H,C$.o-#$/0-4$0B+V$
Elder Springpaw|(K<8I$KC8P$Kn;b$MO72$L2<g$K=6g$Kq<N$Mo6p$N'6f$Oo6:$K>6E$M-6M$M+6X$L3;R$N`5q$Lt6o$K=8l$L(<c$KM6T$Ma6c$Mg6x$Mx6U$Kd<O$M&7-$Mi61$MK7($ME71$M{6D$M*66$L2<.$
Eldinarcus|;Ny63$O:6E$Nh68$
Elekk|(,D*='(r*s&(g*s$
Elekk Demolisher|(*LOZ$*qOj$*^P%$*XOB$*eOO$*yO{$*HP1$*`Ol$
Elrodan|FPL8T$
Embelar|G/de=$
Emony|F(M,+$
Empoor's Bodyguard|F.NZ:$
Enchanter Aeldron|F-^^T$
Enchanter Salias|F-U^V$
Enchantress Metura|F-^^T$
Engineering Crewmember|F<aW2'
Enormous Void Storm|U?7RK$
Enraged Air Spirit|7()O'&'GN.&+IMr%(RNL%'&P-%'bOU%'3OM%'UMf%'8Oj%(9O9%,DO4$+QMQ$(wN_$+WMc$(0Ns$'PO6$'rNI$([Nb$,>O*$(:Mw$,@Nz$,5O9$(vOE$(;OT$'UMU$(#NN$,7OH$(*NY$'XO?$'cO,$'}Ma$
Enraged Crusher|71oey%.*eG%-/d)%2@c*%.Tbo%2,c?%,yd#%2-f)$+ydF$.2c7$.Wc+$0Jf#$.-dL$+mai$.;dU$0Zf#$-Gdq$0}e)$./cD$.de>$0@f-$19e.$1:d1$.bc1$0weI$.4da$22dC$-_e9$09es$.Xdx$.?fV$.5eW$.:bN$-@c7$0Hde$-Bd<$.udK$.Ic3$.Gd{$0Pdz$-af8$.Wf<$+Uc=$.bb{$09e6$1fe[$.ndi$2/cs$1vcR$.ve7$+{db$.AcF$1ZeQ$29d8$/rd`$.@bX$2*d/$-9cl$2=fA$.Ydk$
Enraged Ravager|(.P-@&/%-f&-p-1%.<-Q%.[-'%.u-X%.'-O%-W-E%.t,h%.W,w%.1,}%.G-6%.o-O%.X-R%/,-j$/P-{$.w,y$0*.X$/2-<$.,-?$.*-z$00.K$/V.,$.B-'$/j.7$/9-z$.{-4$.%-$$.f-t$/E.%$.x-q$.L,j$.?-b$-L-;$.+-m$.r.($/8-o$0#.I$.[-4$.K-c$.6-3$.7-=$-y-s$.q-i$/a-`$.?,v$/'-t$-}-i$.b-j$.r-B$/3-T$/k.I$.#,o$
Enslaved Netherwing Drake|-(,N%%(.Me%'hM`$(,MN$(MN*$'nMU$(;N)$(<N9$(CN1$(0N?$'xMw$'{MM$(,N5$
Enslaved Netherwing Whelp|-(FMr*
Eredar Sorcerer|3V;8d%UI8[%UO8i$U^8l$U@8m$
Eredar Stormbringer|3?U^A$
Ereuso|F)B,.$
Erick Nateson|F+`X*$
Erilia|FN@80$
Ernie Packwell|F.9[f$
Erool|F:6Z2$
Erratic Sentry|PX):0$WO:;$Y'9_$W_:'$Y89?$X5:9$X5:&$Y'9z$X,:_$XI9s$XI9E$Xh9t$Ww:W$XP:.$Wg:P$XX:G$Xh9R$Wi:A$
Escaped Dreghood|F4>Y+&
Ether Fiend|7NT6G+OB6G%O&63%Nt6@%O'6U%Na6M$O/6I$O,6@$Nd6X$ND6L$Nt6^$O;6<$Ni6B$
Ethereal Arcanist|F+XY,)+WYO$
Ethereal Nethermancer|F+LYZ)+YYQ%+XYC%+aYb%+HYg$+VYe$+gYU$+VY/$
Ethereal Plunderer|F+hYT(+GYS'+VYQ&+XY8%+PY`$+_Yj$+LYj$
Ethereum Archon|F?'SG'?-SS%>^ST$>lSP$
Ethereum Assassin|F?USC'?BSB%?CSQ%?YS;$
Ethereum Gladiator|F?USI$
Ethereum Jailor|F?1QJ%@$QX%>mQH$?hQM$>xQB$>4R'$>GR6$>PQk$>pQ7$@6R1$?aQZ$>LQv$@&Qj$@.Q{$?UQW$>YQ`$>hQX$>;R1$?rQP$
Ethereum Nexus-Stalker|F?/Sp(?#Se'?5Sb%>}Sk$
Ethereum Nullifier|F@9Q`&>5Rz%>aS,%>9S@%>7Qw%>GSL%><RU%>9RG%>bQ`%>AS*$>YS5$@IRT$@<R,$>KQo$?%Qs$?sQx$>2S,$>oQL$>`QS$@;Ra$@(Qq$>NR2$>>R%$>DRu$>NS7$@8RL$
Ethereum Overlord|F?9ST%>tSI%>cSL%?/SK$>iS_$?7SE$>pST$
Ethereum Relay|U?ESL'?3SF%?3S[%>wSS%
Ethereum Researcher|F?eS<%?9SU$?qS:$
Ethereum Shocktrooper|F@%S='?dS.%?uS;$?MSQ$?`S8$?USK$
Eva|()<T1$
Ever-Core the Punisher|;>VR`$<GY.$?NXP$
Eversong Green Keeper|7LW7^'LL8?&Lf7e%Lw8&%L{7T%Lg7v%Kp8P%LK7l%Lf7H%LT7w%L58U$Kc8P$L38J$Ls7E$Ky8F$L(8K$Mj6+$LC8S$L=8=$LX8*$LQ7F$MM7%$L=7v$L[7O$
Eversong Ranger|FN_8{)M4:x)Lb9N)
Eversong Tender|7NS:E$MV9H$M49x$MZ7z$MC9R$N69J$M+9A$
Evil Koi-Koi|A<Q^N$
Evoker of Sar'this|F,wZ6$
Exodar Proselyte|F(J*w)
Expedition Druid|G<t`L$
Expedition Outrider|G<W_V$<S_M$
Expedition Warden|G<s`@)3F^;'<M^B'<J_5&3L^I&<Z_c&<o`0%<F^/%3W^L%3H^*%<F^N%3)^A%<m^?%3j^P%<V^M$<Z^?$
Experimental Pilot|F<MWC$
Expert's Training Dummy|P)4,V$O{7i$)+,Z$
Explorers' League Archaeologist|F2-T.'
Explorers' League Researcher|F)H^+'
Eye of Culuthas|2ALSN%ANSk%A8SV$A1T1$@ySN$@tTD$A'T,$A-Sf$
Eye of Dar'Khan|AFC:['Fn:j'F':P&F*:u%F':`%G):D%FE:e$F::P$F_:e$FU:t$FU:Z$F>9q$F^:J$FK:0$Fo;#$Et:Z$Eu:f$F4:e$Ff:Z$FW:2$Fw:Z$
Eye of Grillok|U0_R1$1<Rz$0uR[$1IR?$
Eye of Honor Hold|(1sTP$
Eye of Thrallmar|(4cTh&4ZTq$
Eye of the Citadel|U0eR4$
Eykenen|F)$Pi$
Faenel the Drunkard|UOQ7s$
Falcon Watch Ranger|F2>XY)2/XL%2DX?%2&XU%
Falcon Watch Sentinel|F4HTG%
Fallen Druid|F.{Yy1.cZ#&.yZ/%.nZ,%/,Yy$.vZ5$
Fallen Ranger|AGz<^+H#<G&H+<>$H.<P$Gp<L$Gx<8$Gs</$H#<0$
Fallen Vindicator|V?PVn$
Farahlon Breaker|=AcT#%AmT}%AgSY$AAU+$AyTD$AwTi$AGTO$AbU3$AcTO$A?Tl$AjSD$AEU<$AOU>$
Farahlon Crumbler|<<3U{$
Farahlon Giant|=<XUl%<JV2$<3Uo$<AV*$<KUx$<NU[$
Farahlon Lasher|7?>Ut(?gV-'?IV?'?ATs'?^Uk'?VV'&?<V-&?cVA&?sUo&?:UH&@(Uw&?GUP%?>U7%@gTy%@1U>%@bU3%?pV;$@-Um$?BUd$?JTp$?dV4$@=Uc$@FU)$@PTi$@/UP$@'Tp$@6U.$@FTg$@OUI$@WUO$?LTa$?wTi$@9UP$?JV3$?LUd$@tU?$?3U/$
Farbosi|F4me&$
Farmer Griffith|F/:^$$
Fazu|F.G+4$
Fear Fiend|28qcg%8^cB%8fc6$8ocZ$
Feera|F'{+d$
Fel Cannon|Q6<Qm'6JQ^$6*Q[$5sQn$7.Qf$5sR%$6_Qo$5}Qf$6)Qn$7.Qv$6^Q[$6xR$$6DR%$6pQn$6gR%$6LQm$7$Q[$63R$$69Q^$6SR$$6nQ[$
Fel Cannon MKI|P5'Sy&5&Sk%4}S)%5.Re$5GTd$56S3$5_Tn$4{Rt$5*S4$5OTm$
Fel Cannon: Fear|P.phz$
Fel Cannon: Hate|U0Fh)$
Fel Corrupter|F=2[9%<2Zt%=XZW%=_Zz%=vZM%<}Zm%<s[6$
Fel Guard Hound|25;T{&
Fel Handler|22cQs&4:Qy%2gQd%4XQZ%3[R1%3zQi%2XQo$2IR#$2VR*$3sR:$3SR7$4=Qg$4MQo$33Ql$2KR.$3(Qp$3XQy$4,Q`$2UQd$3fR&$43R0$3(QX$3>Q}$4+QH$
Fel Rager|7<Dbe&<&b_&<Qbm&
Fel Reaver|Q5NUE$1zU4$
Fel Reaver Sentinel|Q,8RP&,RTA&
Fel Reaver Sentry|Q60Q_%6JQ}$
Felblade Doomguard|2;^UW$;{V+$<*UL$;nV+$<.V>$;oUM$;uUZ$
Felblood Initiate|G6-Sd*6,SJ)5{S`%5xSL%6@S9%63S_$5wSg$6ES0$
Felboar|2*NSQ(*`SQ%)mT(%)ZOB%*4Sy%+KOk%*CSH$*$Rx$*/SC$)yT1$)qO3$(/P3$)zT$$*&T=$+IOy$,6Qf$)xO<$**RV$*iSG$*AS[$*+Sn$*7SO$)uT=$)xR_$)eO%$(`P>$*NS@$*8Sh$)JO;$*4SY$)zO/$)gO7$
Felendren the Banished|FPs;b$
Felfire Diemetradon|((0QY)+XSK)*PT#(*UT,&(4QH&*@T)&*JSg&('Qd%'{QU%*`Sv%(&QI%*?Si%*GS.%'zR:%*[Si%(;QR$(7Qd$+WS>$('R.$'pR+$+KSH$*SS&$(AQB$(HQ:$
Felguard Destroyer|33NP=$30Q6$2sQ6$2iQW$
Felguard Legionnaire|3.uhk%0Kgx$/`h^$01h)$/jhZ$.fhm$
Felmist|U*[OR'*LST&+LTQ&)#QK%(.N^%*=U5%*ySv%*xU@%(GO5%(CNk%)iS{%*KSa$+2Pu$'>N?$)}O,$)/Qk$*[O%$*bO9$)ORF$)<P?$,/O%$*xRK$)OSA$+#Q*$*0Sd$*PTV$&wR&$*GQM$*4SK$*hNY$*eOx$(YQ[$)jOb$)TNy$+VRU$(tP$$)9SL$+DNY$*RQd$(DNY$*xSF$+,Pb$)1Rz$'KOT$)?S[$)&P`$'zPh$(BO&$)lOr$){S[$,BQ?$+'P>$+.UF$)MO3$)bNq$*-RO$*yPI$*yS&$*^SZ$*SS-$
Felspine the Greater|(*/Oz$
Felstorm Corruptor|F?M_''?I^[&?:[z&?^^J&?Y^o&?T^5&?f^9%?3^*%?E^x$?A^'$?<^c$?b^_$?^[n$?+_-$
Felstorm Overseer|2?5^5$?A^7$?B^q$
Felsworn Daggermaw|(=yZH%<+[2%<k[P$<^[7$</Zv$>+Z:$<5Zn$=qZx$=,Zf$>%Z{$<w[B$=hZI$=NZs$<[[D$=9Z_$=PZN$=qZn$<}Zk$<b[&$<F[#$<J[7$=`ZV$=4[?$=*[,$;l[3$=g[$$
Felsworn Scalewing|(<*[.$=#[8$=WZZ$=NZf$=5Zm$<Y[9$=_Zu$=oZT$
Fen Strider|(43_V%3rd;%4Qd;%11^O$3VbL$3pc<$1c^Q$4'^4$4Nb8$4a`r$5#`F$6/_B$3kd#$3tdO$3tcK$4q`Z$4y`8$3O`:$2d`.$3u_4$6/^}$3eb7$5b_V$4k^M$2T`Y$3y`F$3Bd%$40^Y$1L^S$4waZ$2y__$2g__$4>^e$3c`M$2G[z$5'^s$2k`m$18_*$4OaV$2t^0$4D^0$4NaE$6,`Y$4HcQ$1x[Q$4Q^Z$1^[?$5A^m$3`^,$2E`&$
Fenclaw Thrasher|(5Sb<%6%bS%6%bB%5lb4%5ebc$5Vb&$59bH$57bY$5{b7$5tbb$5dbt$5Pb.$57bj$5Gbk$5?b>$5Pbe$5cb/$5qb>$
Feng|(1(RI$
Fenglow Stinger|(5>gm$4ph9$4Kh,$4Gfz$5,gz$5:gS$57gt$4hh3$43h1$41fo$44h#$54gd$
Fenissa the Assassin|J.J.l$.1,j$.3.*$
Feral Dragonhawk Hatchling|(NS9u%MI9^%M99D%NS9J%NO7h$N?9i$N19i$NN7}$Mw9{$NH8M$NW8^$MT:#$PN9l$N79K$N18[$Mo9s$N.:/$N%:&$PZ98$NN8g$NO9V$NK:J$N/7k$ML:I$MK:*$N@8S$M,9<$NB:O$N[7p$NX9`$N>9{$NY7Q$MT:>$Mp:)$N?8b$MK:6$N$9s$NG:9$NF9?$N/9y$N+9F$NK8,$N&:;$Mr9O$NA:A$PW9b$MT9U$MM9?$N9:K$
Feral Tender|7P_;#-QG;d*QT;Z(Pr;5(Q0;C'Qn<)&Qi<5&Q4;U&QD;S%Pm;&%Pf:b%QL;M%Px;:$Pd;1$Q>;N$Q(;S$Q:;b$
Feralfen Druid|F3NcV+3%cD%3nc/$4&c&$3lbP$3Db[$
Feralfen Hunter|F3hc&'3ZcU&3^b_&3Lbi%3QcF%3cbY$3gcB$3LcU$
Feralfen Mystic|F3^cE&30cC%3dc)%3Ibb%3dbb%3pc'$3Lbo$3abT$
Feruul|F(<+>$
Fey Drake|-8Cb$%9?at%9yab%8wb,$9*ay$8fb.$9aaT$9>bA$9May$8Qay$9Wao$9,b+$9Va^$8Tb.$98b/$8zau$
Fiendling Flesh Beast|U;j[f%;{[g%<)[X$<([K$<5[J$<F[_$<3[a$;v[O$;z[D$<9[T$<A[G$
Fingrom|G>O[Y$
Firewing Bloodwarder|F-4Uh(-[Ur'-RV2%-TUU%-3Uw$-,Ul$-[Ue$-AUe$-GV-$-*U{$-EV?$-NVJ$-OUg$
Firewing Courier|F./XX$
Firewing Defender|F-VUT(-MV0%-<Um%-TUq%->V0%-VV#$-,Uc$-aUj$-JVJ$-,Ur$-CUZ$-:V%$
Firewing Warlock|F-HU{1-@Ut(-3Um%-GUl$-ZUt$
Flamewaker Imp|24USK&2cR^&4eS0%2QRv%4dRj%4ZRV%2ORV$4fRM$4jS>$2ORg$2`RF$2VRL$2sRW$4SS)$2fRr$4fRv$2LRG$2iRN$4jRY$4_S#$2pRj$2WR=$4SS8$2`Rj$
Flaming Aspect|7*i(6)*X(.'*q'{&*_(;%*`(#%*s(1$
Fleshfiend|U?%Ri'?3Re&>{Rs%?-RS$>dR`$>TRf$>yRU$?@Rm$>pR_$
Floaty Flavor Eye|U9`^--:;^1)9G[y':B^+&:(^1&9t^-%9V[}$9F^)$90[k$9e[p$9z^;$:I^=$
Force-Commander Gorax|G3GUU$
Foreman Dunaer|F({,M$)5,B$
Forge Camp Legionnaire|25JTY&4}T7%5CT8%5CTC%5>TM%5?T_$5,Se$5+Sz$4pT#$5HSo$55SG$5QSv$58T-$54Sl$5;Ti$5FT$$4xT,$5VT_$5STN$5XRr$59S^$5CSI$5nT^$5(T*$
Forge Camp: Fear Quest Credit|U.ghj$
Forge Camp: Hate Quest Credit|U0-h*$
Forgemaster Morug|3@gVY$
Fouled Water Spirit|7/[-C(/K-;(/Z-,(/i-P&/T-O%/f-7%/I-P%/L-,$/C-D$/Y-W$/g-^$
Frenzied Ghoul|AUU8b'Ug8d&U,8X%VJ8Z%Uv8e%U-8i%V18a%U98h%Ud8W$U`84$U889$V99G$Vg9V$Uk91$U49'$U>8Y$Ty8}$
Fulgorge|Y13VA$1kX>$2JY,$
Fungal Giant|<3ee5%3Uep%31e5%3<eE%3Ee4%3peO%3<e%%3Me^%39eT$3Zee$3ZeQ$3ceI$3.el$3EeQ$3Xe2$
Furan|F(=Ox$
Furnace Guard|2<Hb+%<Ib>%<Xb@%<Yb-%
Fyra Dawnstar|F)sNI$
G'eras|V.m^>$
G'eras Vindicator|G.m^>'
Gan'arg Analyzer|2;kcK);8bf):$c#)9Qc`)
Gan'arg Engineer|2=<T>*=/TR)<}T$'=fTG'=DTN'=7T1&==T_%=YTH$=_TT$=rT@$
Gan'arg Mekgineer|2@fV;'@EVE'@RVc&@rVV&@FVX%@PV1%@KVP$@eV^$@;VI$@vV5$@YVI$@VV;$@[V*$
Gan'arg Peon|36>Qv,6EQX+6%Qu+7#Qr*6dQY)6ZQw)74Qk)6UQV(6nQv(6SQg(6@Qf'6fQg'6tQe'62Qe'7-QZ'6JQy&5yQl%6+Q}$6iQN$
Gan'arg Sapper|257Th-5:TX*2'TT*23TA)2/Td&50TP%1vTR%50T`$52Tp$2*TH$2:T8$
Gan'arg Servant|25`Tb*5(Sm(5ITd'5&Ro'5,S{&5.S+&5bTn%5=Ri%5PTm$5/Re$5)S4$55S2$5=Sr$4}S,$
Gan'arg Tinkerer|2/%hv*08h&)/ehW'0)h7'.^ht'.Wi0'0Rh'&0Hh4&.uhq%/*i%%0;gw$
Gan'arg Warp-Tinker|2?1X<(>vWm&?9XJ%?.X,%?@Wu%?#X1$?`X'$?<X1$?IX-$
Gangled Cannibal|AI^:(&Hu:5&Hc::%IM:,$Hf:)$H^:1$IG:6$I6:'$I$:'$I5:2$
Gangled Flesheater|AIo:_(Iz:`%In:R%
Garadar Credit Marker|U08c=$
Garadar Defender|G0Gck)0Xc+(0DbT'0bcT&/scJ&07c@&0Qcf%0$cR%0Ob`%0Tbp%0Kc1%0_cA%0;ba%0Rc#$0Ycg$02bj$0&c#$03cn$0)bp$
Garadar Wolf Rider|G0@bO%0Xck%
Gardok Ripjaw|F,JY@$
Garg|FG=7($
Gargle|F4re#$
Gargoth|F/M[u$
Gava'xi|F,MeC$
Gelanthis|FO67J$
Ghermas|F'y+b$
Ghostclaw Lynx|(IE6X&HV8z&I.6k&I572%Hp8{%HW9A%IN7>%I>7=$Ib6@$Il6N$HK8-$HV80$Ht6v$IP6Z$HD9X$H-8O$I@9o$I99h$H387$H*9-$Ii6^$Ht96$IM6B$Hc9Q$HO9Q$Hf8t$I66T$I$9@$
Ghostclaw Ravager|(Gf;#%GA;R%GW9s%G,9A%H'9_$GW;X$Gj:Z$G;:a$G[;z$Fv8@$GL8r$G[8y$F^8)$GO:f$G%88$GG<3$Gh;k$Gk94$Gb;?$GY7r$GB9k$Gn8[$Gs;=$Gs9a$H29j$Gr;L$Gr:v$G[9.$GG95$Gd8h$Ga:a$Gs;+$H*9p$GN8$$GN;-$Gn8J$G5<.$Gp:M$Gs8f$Gj9E$Gl;U$GF;o$Fx9<$
Ghostlands Guardian|FIP9O&IS99%HI8Z%I=9R%HU8^$Ik9;$IA94$
Ghostly Denizen|A0*TK,0@TG)0?T:$0>Tg$0'T>$
Ghostrider of Karabor|A)qNq3+4O+'
Giselda the Crone|F+S`o$
Glacius|7<XS;$
Gloresse|FOx7y$
Glumdor|F;:aT$
Gnome Cannon Shooter #0|U9Z^C$
Gnome Cannon Shooter #Shattrath|U9=^H$
Gnome Cannon Shooter #Singing Ridge|U9X^s$
Gnomeregan Conjuror|G3+OO%
Gnosh Brognat|F:z_+$
Goblin Merc|F%PNL'
Golden Crawler|(KV<`%KX<C$Ky<t$L8<k$L5=$$N2<4$NZ;f$LH<l$NZ;T$K^<,$Kd<f$
Golden Gryphon|((^Rn$
Gordie|F..[k$
Gordunni Back-Breaker|F0:^b&02_1%/o_Z%/d_l$0;_Q$0>_3$0I^l$0F_A$/j_A$/[_U$
Gordunni Elementalist|F0+^l&/q_C&06_C%0U^z$/a_s$/b_P$0+_M$0E_,$
Gordunni Head-Splitter|F/U_i%/n_F$08^{$/i_T$05^_$0L_K$
Gordunni Soulreaper|G0>_:$
Gore-Scythe Ravager|(9E^h(9S^l'9l^a%9b^p$9:^U$9X^`$
Goretooth|,1Bc0$/'ea$,9`7$/Cf:$/zeG$
Gorr'Dim|F;Uas$
Gralga|F,gY7$
Grand Anchorite Almonen|G.j^2$
Grand Magister Rommath|IPI8d$
Grandmaster's Training Dummy|PP+7h%)-,[$
Gray Elekk|((k*r$
Great Blue Elekk|((n*q$
Great Elite Elekk|()G^-&
Great Green Elekk|((o*r$
Great Purple Elekk|((p*q$
Greater Crust Burster|U;{`B$<T`-$
Greater Felfire Diemetradon|().O^')(Or&*6O@&,@QA&+PP<&+ZP#&(vOr%,0Q;%+lO{%*)OD$,<QQ$&_Ox$'8P#$*7O1$+vQ.$'IP2$(WPV$'>OQ$&WOm$'JOj$)-Oz$'POa$(tP%$*.O:$',Oz$,%Q1$'GP$$&{Om$
Greater Spindleweb|(Gd;1&GL<'&G[<5&G^;G&GZ9d%G><4%GV:n%Gc:[%G;9=%G{9f%GP:x%Gj9c%Gd<&%Fk9T%GT9;%G`;`%GS;1$Fa9C$Fm87$GS;c$Gc9r$GX8l$GM9.$H)9b$Gj;E$GO<9$G^;o$Gi8m$Go8L$Gz;7$G{;#$Go9$$Gk95$G>;y$GZ8U$Gf:u$Gr8r$H+:Q$GM;N$
Greater Sporebat|(7ofd%8#ff%7DgV%7)gL%72g`%4+eY$7kfW$8(g&$7lfy$7sfN$4;h;$7dfP$4LfF$2ff6$6^fZ$6Zfp$3Qdq$6McY$37f_$7mg@$4Eg}$78gS$6pg:$5=g^$7PgH$8/g@$7tfq$6rf_$4)da$5?g{$46g$$7Tf3$3&g9$7bg&$6Gem$69aV$75eD$7bf_$6RgW$4Sf^$7zfz$6sgJ$3lfU$6Jbd$7sg)$3ydo$7,fi$4)fh$4ph,$7cf>$4,f3$5tg:$6:fs$3}e2$4Ef>$3ndj$5.g+$6aec$6Tg>$7bgK$
Greater Timberstrider|(*(*4'+5*>&)g*r%*')U%+F)7%)o*H%+E)G$*+){$)>++$+D)d$+;)N$*'*E$)>*1$+$*($)F*r$*7*L$*u*l$*&)>$)k)q$*Z*T$*3*m$+N)K$
Greater Windroc|(1nfq'0ag2&1Kfm%0bg($11fA$2,fD$1'f3$
Green Wind Rider|(+NT;$
Greengill Slave|FWU7U-Vz7m,Ud7{+Us7t)WB7x)WE7T(W27d(W@7h(V;7o(VH7h(W57t(W`7s'W^7`&W_7d&V+8#&Vu7t%VU7j%
Grek's Riding Wolf|(,SY8$
Grikkin Copperspring|F-uaZ$
Grillok "Darkeye"|F1:Rd$
Grimnok Battleborn|F8>`s$
Grimscale Forager|FMZ<L5Mi<,1Mh<@0N$<;/MM<K*Mp<8)MF<J(M`<6&Mt<*&Ms<I&MT<_&N.<1%MB<U%N9<6%N,<?$Mf<R$MJ<>$Mz<L$N-<*$
Grimscale Murloc|FM4<Q1L^<Y0Lu<V+M$<I*LM<^)M=<@'Lh<b&Lh<Q%M:<L%L_<j%M)<c%M(<T$M$<@$LM<e$Lx<f$
Grishna Arakkoa|F<G^H$
Grishna Falconwing|F>IaU%>gaY%>Oag%>[an%>%aD$>Oa{$>-aJ$>?aJ$
Grishna Harbinger|F>Ba<'>jaq&>>ae&>rab%>_aC%=}au%=bah%>?aR%>*aZ$>LaJ$
Grishna Matriarch|F>oaR$
Grishna Scorncrow|F>haV&>FaD&>[aM%=cam%>Ja`%>6a`%>vaa$=vas$>(ai$>6aS$>jam$
Grishnath Basilisk|(>RaM'>jaf&>Xa^%
Grisy Spicecrackle|F/K[t$
Grizzled Brown Bear|(-`+m%.,*M%.f*c%.m+:%.W*X%,j+D$.U*+$,`,a$,?,($,J,l$,8,S$,B+Y$,I+L$,^,5$,H,Y$-R,8$,5,A$-U+<$-k+C$.{*b$,A+j$-v*l$.$*s$,W+f$/#+*$-1+G$-F+D$.k*s$-d*i$-I,,$,k,*$-;,7$,i+Q$-N+#$.D*A$,t+8$-/+R$.8*,$-&,($->+1$-++*$-C*}$.&+h$
Grizzled Gladiator|FP%7=$
Grovestalker Lynx|(9Kaf%9QaO%:$ae$8Ua{$9Db($9HbG$8sb3$91ao$98bJ$96b%$9@am$9_ae$8Ib5$8Ia}$9:ab$94b4$9(ap$
Grulloc|G;a^O$
Grunda Bronzewing|F2.TS$
Gryphon Rider Guard|V+kWw$
Guard Captain Cragtar|F4ATI$
Guard Untula|G4ze&$
Gul'dan|I)oR'$
Gurgle|F4se#$
Gurok Event Controller|U1SgK$
Gutripper|)2)fm$
Haal'eshi Talonguard|F1-Xa'0SXQ&0PX=&0UXb%0bXf%1BX`%13XT$0tXb$0gXN$0aX;$
Haal'eshi Windwalker|F0zXc'0CX>&0nXq%0SX4%08X9$0VXF$
Haalum|F&oOo$
Haferet|F(?+@$
Halduron Brightwing|GPH8e$
Harbinger Ardonan|U)F^.$
Harbinger Erothem|F/&_&$
Harram|F+TNy$
Hatecryer|2AeWg$AxWh$ArWG$
Hathyss the Wicked|2,H^0$
Hauteur Reborn|7*b(&$
Heckling Fel Sprite|22cR`)4eRT(4cS0'4cR}'2VRm'4YSM'2QRJ'4fRi&2pRh%2fRr%2`RF%2ORz%2WR=%2qRW%4gS>%4KSM%2ORU%4WRP%4SS*%2iRN%4RS9%4_R[$2_RS$2ORg$4^Rh$
Hellfire Combat Dummy|P3CUT'0?T['
Hellfire Combat Dummy Small|P0@T[&
Hemathion|19:c,$<%c@$
Heroic Training Dummy|SP&7g$)/,Y$
Hexxer Corpse|FG?7'$G378$
High Chief Bristlelimb|F-0*4$
High Elf Ranger|F+HX7&+mWw%+UX>$
High Elf Refugee|F/0[M&
Honor Guard Greyn|F2(TL$
Honor Hold Archer|F2=SK(25T8&2)T($2.Ta$1jT0$1uT($2<Ts$2?T3$1iT<$
Honor Hold Cavalryman|F2@Sq&2*TC$
Honor Hold Defender|F1lT8-26T,'2CTz'1yTL'2?TX'1yT?%2(TE%20TO%2-R*%21T?%1VTX%2&T5%1^T?$1_TI$2)TZ$2=R*$
Honor Hold Gryphon Rider|G4qPx&
Honor Hold Miner|F20Tq(
Honor Hold Scout|G5KRM)4vPw(4mPs$
Honor Hold Scout Archery Target|U4zP{&
Horde Halaani Guard|F/PeC(/_eN%/ne6%/BeM%/Oe,%/_e>$/SeM$
Hound of Culuthas|2A,S@&A&T1%A8T2%ADST%A8T#$A?Sn$A+SY$@zS[$ADT9$A4SO$A.TK$@{Sp$AFT#$ALSc$@}TI$A=SJ$
Hulking Helboar|22WXv&0lV3&41XM&2}Yw%31Xw%2eYe%0XV6%2dY+%2xX}%1fX^%4WXW%2aYR%2gXq$2aY>$30Z$$44Wx$2,Xq$2NY.$2qYc$47Xf$2}Yl$2FY%$4AXT$2nXz$3{X3$2<Xw$0DV1$2zY6$4IXN$3=X{$2tYU$2$Xi$2jY6$4$Wz$42XA$3uWs$3$Xl$3:Y-$4<XB$2rY>$3(Y,$2UY5$3/Y5$25Y%$4FXE$2iYE$2VY&$4DX2$0NV#$
Human Refugee|F+}[+&+}[;&,1[/$,5[?$
Illidari Agonizer|2)IOm,)EOc()@OW%)IOP%
Illidari Dreadbringer|2(dSp$(WT1$)DT2$
Illidari Dreadlord|3)wMq$
Illidari Jailor|2)IOq&)?OX$)IOP$)COg$)NOf$
Illidari Overseer|2*eOK%*lOt$*PP,$*DO5$+$O{$
Illidari Painlasher|2)CT3%(hSo$(VT4$
Illidari Satyr|2(DSy%)NT1$)ATI$)NSx$),T5$
Illidari Shadowstalker|2)RT@$):T4$(VSt$(JS}$
Illidari Shocktrooper|2(MT$((kSt&(yT>&(QT4%)#Sr%)bT/%(JSs$)#TQ$(XTV$(ZT?$)@Sx$)CT5$(OTX$(eTF$(kT4$)7Sx$(^T,$)VT,$(STF$
Illidari Slayer|G'&QO%
Illidari Taskmaster|22XZQ%2*Z=%2@ZT$1xZ/$2XZe$2KZC$2hZ&$2VZ0$22ZR$2=Z7$2kZQ$2iZ9$
Illidari Watcher|G'$PU'
Image of Agent Ya-six|U>jRx$
Image of Commander Ameer|U>jRx$
Image of Socrethar|3A?St$
Image of Technician Zhanaa|F(8)?$
Incandescent Fel Spark|76)Sy&6IS-&6NRe&6MS8%6@S}%69RU%68S4$6GRo$6RRv$5ySV$6@S^$6@Rw$6KSb$6ASQ$6:Rn$6ASj$6YS,$
Incineratus|82%bO$
Inessera|F/D^q$
Infected Nightstalker Runt|('U*l((q)s'),**')%)f''n+{''h+n''t+J&)r(r&):)c&)B)9&*$(B%'J,.%)r(^%'O+/%)5(D%)A)%%(s)T%)$)-%(t)(%'c+M%'e+$%)H(d%);(^%)^(g%(v)?%&m,?%'B+D%)*)Y$)(*3$'}+T$)^).$(i*0$(H)r$&Y+X$'O+y$*.(r$'O+d$(G+m$)M)j$'O*z$(Z*#$&V+.$(X)p$([)a$*?(1$(e)#$'r+2$&J,($&U+j$'z+:$)`(Y$(9+o$(T*1$()+4$
Infected Wildkin|F/R*y&0+*r%/l*d%08*s$/x+3$/n*p$/J+D$/j+=$/a*R$/H+&$/k+1$/B+;$0&*X$
Infernal Invader|24;Sv.
Infernal Warbringer|22HRP(2XRP&4gRs&2SR_%4lS=%4eSH%2LR@$4NS1$4MS@$4QRy$2URw$4DSR$4URc$4PRU$2{Rh$2ERi$4VSP$4pR`$2LRr$4ES9$4nRO$4gS)$2rRb$4yRV$2URE$2zRT$4SRn$2rRr$2oRH$2hRU$2cRt$2DRw$2gRj$4iSS$
Infested Root-Walker|7*dXa%,AZh%*/Xl%)-[i%)i^D%+kYQ%+2Xs%,2[W%+xYv%*6Xb$,@[Q$)>Y5$)mXy$*GXi$,)Yp$*pXw$+SY5$,FZx$,'ZR$)2YF$+KY,$+<Y$$)ZY)$)6^/$){Xe$)7[o$)+^)$*<Xj$++Y$$*TXg$)_^6$*fXm$)2Y;$)wXp$,/Z_$+?Xt$
Initiate Colin|FP(7K$
Initiate Emeline|FP(7J$
Injured Draenei|F(A%_)
Injured Grunt|F3`O^)
Injured Nethergarde Infantry|F1bT8'
Injured Night Elf Priestess|F(-)@$
Injured Refugee|F/R[m).V[C&
Injured Sha'tar Vindicator|V)H^0$
Injured Stormwind Infantry|F1bT7&
Injured Talbuk|(/$go%-D`q%.naU$
Injured Thrallmar Grunt|F4@TI'
Insidious Familiar|2?M_''?T^5&?Y^o&?:[z&?3^)%?I^W%?X^I%?g^9%?D^w$?B^'$?+_-$?<^d$?[[n$?I^d$?g^J$?b^^$
Instructor Cel|FOh7o$
Interrogator Khan|G,Gc0$
Investigator Asric|F/.[E$
Invis Bookshelf|U:GSS$
Invis Dresser|U:;SG$
Invis Footlocker|U:>SY$
Invis Teleporter|U?IQ)$
Invis Weapon Rack|U:DS@$
Irespeaker|2X(9%*We9-%Ws9,%X)9-$
Ironforge Paladin|G3>Oq(
Ironjaw|(-[VZ$
Ironspine Chomper|(.)VP%-cX'%-{Up%.2Up%,RUj$.$Ue$,IWv$.%V<$,dUm$-p[X$-iU^$.1Vf$.-UX$-4^:$,l[*$.-V#$,lZy$-S^&$./VE$+oWO$.2Vq$.%V^$-L^A$.$Vq$-yUY$
Ironspine Forgelord|2ACUV$AXV>$A6V1$
Ironspine Gazer|(8#fe%6[gV$7sfJ$7ifO$5}gR$6SgQ$7Rdb$5bgl$7ReB$7;gY$6wgQ$6ZgH$
Ironspine Petrifier|(.wWQ&-r[*%0?[j$0[[F$/^Zs$0a[V$-YZ1$/D[&$-RZA$-QYV$-VYI$-DY6$/tYD$0H[@$.z[&$/$Z[$-MZn$/7YX$-D[+$0H^)$/3Zz$/eY+$0C^2$-LZ5$0G[t$0U[N$-WY{$.=[,$/U[&$
Ironspine Threshalisk|(7Xdm%6kgV%63gP$7tfW$7Gg`$6pgH$5kgd$71gP$6@gQ$7We/$7.ga$5Qgm$7(gW$7mf;$7iey$5rgY$7XeP$
Irradiated Manager|F<[W7$
Irradiated Wildkin|F/>+7%0(*g%/b*Y%/@*y%/c+/%/g+$$/Q+<$/H*n$/g*t$/w+,$/s*U$/u*d$/v*v$
Irradiated Worker|F<TW8)<MVx&<ZW1$
Iz'zard|F/>^1$
Jakk|F3bUR$
Jane|FQv:>$
Jara|F2Wd)$
Jessel|FQw:<$
Jia|(2BXJ$
Jim Saltit|F.2[n$
Jir'see|24dTm$
Jurion the Deceiver|AFr:f$
Justinius the Harbinger|G3<Ol$
Kalandrios|81dbh$
Kalara|F+jT1$
Kaliri Matriarch|(0tXa%0<X8$0eXf$0^XK$19Xj$
Kaliri Swooper|(0[XL%0rX[$0uXo$1:Xi$09X=$0}X[$0lXe$
Karnaze|F:__{$
Kataru|F0s[O$
Kayaart|F(I+E$
Keb'ezil|2,RYF$
Keeper of the Cistern|F,`Pb$
Kel'gash the Wicked|GFU7[$
Kelara|F/4_;$
Keyanomir|FOs8%$
Kil'sorrow Cultist|F,&aB'+m`x'+c`j&+wa+%,-a#%,/a/%+La<%+paK$+ka,$+Ya+$
Kil'sorrow Deathsworn|F+ka.),-a))+r`c'+V`p',*a5%,'`Z%+xa9%+e`t%+Ya+%+Qa?%+ra/$+ba7$+K`s$+O`g$+u`x$+tL}$+paM$
Kil'sorrow Ritualist|F,?fI',(fJ'
Kil'sorrow Spellbinder|F+pa/(+c`f%,,a/%,-`{%+Ma:%+Ya+$+oaK$+p`r$+W`b$
Kinamisa|FN[8M$
Kirin'Var Apprentice|A:WRZ*:fRb$:URn$
Kizzie|F<IW+$
Knucklerot|BHT9w$
Kor'kron Defender|G+?Ss(+3T'(+eT<&,>TL%*VRk%,ITK$+TT1$+0Sl$+XT%$+IT*$
Kor'kron Rider|F+7S}$+ASn$
Kor'kron Wyvern Rider|F+MT($
Korgaah|F;fa5$
Kraator|6-8Q`$'LR,$*<RB$)EO@$
Kristine Denny|FOy8,$
Krugash|F::ZG$
Kugnar|F,VY3$
Kul Inkspiller|F4`Tk$
Lady Shav'rar|F+KQi$
Lady Sinestra|.%1Nc$
Lagoon Eel|(3sa='37aC'37am'3baH%3Xa:%3Ba1%3IaC%3SaZ%3ya*%3{aP%3U`t%3saF$3dag$31aS$3RaE$3,a`$3da%$3l`u$3ja_$3aaT$3g`k$3Oa2$3Qau$3Pai$3[an$3Fax$
Lagoon Walker|F3da3)3Eab'3;aV'3la.%
Lakaan|F,-Pz$
Lake Spirit|70{bG(1Fbg'1'c.'19bI%18c'%1.bp%1JcN%1[c-%0pc<$1:cM$0rbj$0gb>$19bi$0zb{$10ba$18bU$0VbA$0ebG$
Lake Surger|7/0f>'.lg&%.pf[%/(f^%/8fC$.zf<$.Wf^$.bfV$.nf@$._fh$/Pf4$.jfh$/EfH$.zg&$.WfN$.xfj$.Lfj$.{g2$.Pfx$.ifN$.Og/$.tfN$
Landraelanis|FO&91$
Lariel Sunrunner|V:GTc$
Lashh'an Matriarch|F8Zb`$
Lashh'an Talonite|F90b>%8_bU$8obH$8gbO$8[bF$8{bG$8zb9$
Lashh'an Windwalker|F8WbT'8JbI'8cbJ&8eb_%8KbS$8rbQ$8Pb_$
Lashh'an Wing Guard|F8SbQ(8fbJ%8ybJ%8kbY$8gb=$8qbD$
Laughing Skull Clan Ruins Credit Marker|U1fd_$
Leatei|F/%[C$
Leeli Longhaggle|F+gX%$
Legion Fel Cannon|P<8ZW%<VZR%A(Uw%@MVJ$@YVI$A<UJ$00h($@uV6$0Kgw$ADV;$*YU&$.phi$A3V+$A1Un$*`U0$@DVV$@<VI$.ehl$.zhk$A2UZ$@cV7$AAUy$
Legion Fel Cannon MKII|P;vbe$<Dbx$?Z[n$8qcX$8bcB$?9[x$8hc6$8vcc$?,_/$?D^y$<%bk$?N_%$?A^#$
Legion Flak Cannon|Q<Lb>%<,bc$;wbf$<Dbx$<[b:$<'bl$<Tbh$<Bbc$<^b,$<Fb/$
Legion Hold Fel Reaver|Q*oUC$*7UA$
Lelorian|FPC82$
Lemla Hopewing|F+VWj$
Leokk|)>N[h$
Leper Gnome Laborer|FOc8Z)
Lesser Nether Drake|-8H^K%8^[`%8`^#%8q^Y%8g[t$8y^i$8R^7$9,^e$8b^g$8f[T$8S[P$8_^3$8[^@$8J^X$9'^[$8g^J$8p^i$8i[b$
Lesser Scourgebat|(G::X'Fm9s&G[:U&G69s%G*:$%G;:e$GH:^$G=:*$GF:o$G%9m$GO:Q$G5:}$G%:2$GH9w$Fy:($GL:y$
Levixus|3)vZl$
Lieutenant Commander Thalvos|A0(TK$
Lightning Wasp|(>G`2&>P_m%>[`C%>G`@$?*_S$>p_n$>w`4$?0`($>S_x$>__i$?#`%$?._u$>O_`$>i_I$>i`2$>o_Q$>}_Y$
Lightsworn Vindicator|F){ND()wN3&
Lisaile Fireweaver|F+gVM$
Lisrythe Bloodwatch|F-m^2$
Lithic Oracle|F)b_?%)h_/%)x^{%)X_#%)s_,%)t_;$
Lithic Talonguard|F)R_/&*(_'%)h_;$)x_3$)q_#$)^^w$
Living Cyclone|70WgS%-of&$/7h5$+oeU$-ffP$0cev$1#fr$.7g}$1mfw$/9gp$-Lg8$0ifD$-_gI$-Uf<$,Kf}$
Living Fire|7.o`r$
Lobo|):O_i$
Lord Illidan Stormrage|G&rPb$
Lord Klaq|70X_C$
Lord Xiz|F-a)h$
Lost One Refugee|F.T[Y$.G[`$.S[K$
Lost Spirit|A),Zb&)/Zv&(vZV&*[^>%*c^*%*T^%%).[-$)FZn$)OY_$)}[s$+>^%$)VYC$)$Zq$)6[&$)<Zw$)>YO$*L^5$)LYP$*o^A$(oZf$+4^($+#^J$*A^/$)`YO$*7^/$)3[7$)EYW$)EYF$)y^.$+3^2$*n[y$+2^?$+:^9$+$^?$)WYX$
Lost Torranche|('aYl%'qY`$()Z&$'qYk$(#Z<$(+Yg$'{Yt$'wZ*$'fZ.$
Lothros|2)>TA$
Lower City Healer|F)jZl$
Lower City Operative|F)iZk&
Lump's Quest Credit|U,ab0$
Luzran|BIR:&$
Lyna|FP?81$
Lyria Skystrider|FO)8X$
Madame Ruby|F.,[o$
Madrigosa|0VX8a$
Mag'har Grunt|F5<W7'4pW3'5EWW&5*WO%5NW:%5*Wg%4}W2$
Mag'har Hunter|F5cW*%5RWl%4uWT%5'WC$5ZW8$51W1$5RWJ$5PW'$4:W6$4WW?$5'W%$4AWA$58WP$4KWD$
Mag'har Pitfighter|F0RcT$
Mag'har Prisoner|F1SgT'1JgH&1Wh$&1YgF%1;h/$1+hD$0nh>$2.gX$1bgo$14h@$0{h<$2,gp$
Mag'har Refugee|F/M[y%.f^?$.W[V$
Mag'har Watcher|F5OWc)5OWw%5aWt%4sW$$5SVu$43WC$4aW-$5GVy$4xWU$4fWX$59W*$
Mageslayer|7:AS;(:NSA%:7S_%::S)$:TSL$:,S`$
Maggoc|G:?^q$
Magtor the Blind Watcher|F*Q)P$
Magus Filinthus|F1fT5$
Mai'Kyl|GO$7v$
Maiden of Pain|25?TX$51TP$2#TU$52Tq$2/TD$20Tj$
Maiev Shadowsong|G)SOa$
Makazradon|3*UTm$
Mal'druk the Soulrender|G8ufn$
Male Kaliri Hatchling|(0iXr$
Mana Seeker|7:ASP&:NSD%:?S?%:*SL%:ES^%:6SV$9zSR$
Mana Serpent|(O66G(Nb6;'NV6N&Nr6L&Nu65&NP6G$O<6T$N{6^$O%6B$Ni6`$O/6U$O368$
Mana Shifter|(IJ:V(IB:_%IU:[$IG:e$IW:H$I6:R$I?:n$IU:v$IM:?$Ib:o$I?:H$I6:e$
Mana Snapper|(<>SR'@jSu%<,Sl%@iSd%>8TH%<8Sg%?;Vk$>%XB$>^Tb$>YU3$?*V/$<#T#$@TSb$=qSw$?RT<$<AT#$>(T4$>YTz$>QT[$@bTE$>*TU$=oT'$@jT,$<0S5$<8S=$
Mana Stalker|7MZ;C(M{;%&Mj:y%N.;-$My;6$
Mana Wraith|7<.V{*=DVx&=EVh&=6VN&=IVJ&;wWS%=>Wa%=.Va%<8Vt$=LVw$<#WE$=4V<$=AVX$=+VC$<}VP$=MW*$=NWH$<&WQ$=KVZ$=HW4$
Mana Wyrm|(QU;61Q.:f1QV:w,Q&:a&Q<:f&QQ;.%Q%:n%Q`;/%QC:s%QB:Z$
Manawraith|7M};.(Md;'&Mk;5%Ma:t$MT;A$
Manni|F47Ur$
Maranem|F+WO7$
Marauding Crust Burster|U1iU_)4*UR&1iU7%1uU-%4VUB%1nUV$4%U[$44UF$2*UJ$1QUy$1UUX$25UY$4nUA$1xUN$2#Uo$1YU6$4GUG$1uU?$1^Up$
Marcus Auralion|F&wPf$
Marge|FG47<$
Markaru|(@SU<$
Marsh Baron Brok|F3>aY$
Marsh Dredger|70P_/&0>_K%0u^j%0R_A%0h^Y$0[_&$07_6$0j^f$
Marsh Lurker|70Z_;&0w_+%05_@$0g_($0S_-$08_P$0F_B$0u^^$
Marsh Walker|(4=f6$5rdH$3TfG$6`fB$3dfk$6Tfz$5?ea$6Rem$4=ex$6mev$3tf_$5beD$6:d4$77eQ$4<fw$4Uh:$6iee$34fv$4rd^$6*g4$2wf5$3(g#$
Marshfang Ripper|(53_H%5k^n$5,^P$5n[>$44_e$4g[W$3b^7$4T_K$1S[=$4W^s$56^m$4X_?$4`[=$4h^d$4h^?$5#[b$5$[N$6R^{$4q_$$5@_L$5a_J$6S^J$4p[=$4z^C$19[E$4`[O$5k_S$6@[=$6'^x$4h_O$5/[6$2P^H$5^_g$1_^P$4)[O$4B_$$4T_p$4V[i$6F_C$4q[M$4D^S$45`%$6S_D$5{_5$5<_=$3}[g$68^s$1P[L$3n^B$43^b$4e^S$5'[=$4#^1$6=[X$5X_4$5X[<$4+[_$10^Y$4f[h$4y_:$
Marshfang Slicer|(4=ej%44ey%4acy%3Jg'$3ve*$5,d_$3Cfw$3ud`$57dM$2rg.$44f-$3ldx$46fO$41dG$3}dW$5,d6$4)dr$2gfz$3Zdl$3RfU$3edq$3td.$3Rda$4-e9$3YdG$3les$4,fD$3mfg$3.fi$3{fr$3Pd/$4$dh$4#fe$4ddR$5Hdy$3>f4$2kfh$4Cdy$
Marshlight Bleeder|(5igG&4Jf&%67g#%6Pfc%7/d@$4Sf,$4Jf3$6Iec$70e^$6Ve[$57gD$6ff0$6gg>$5(fw$2jfF$2qf:$2pf+$32g>$6VfT$5}g?$6Qf%$4NfW$6Qf4$6UfF$6xel$5/g6$6Yg6$4^fg$7.e*$7'fa$6med$6Ag@$6Ef{$4DfL$5AgI$6He}$
Marshrock Stomper|(6n[E$6b[5$6e[k$68[9$6k^F$6i^)$6k^Y$6d_2$6v[r$6W^u$6p[8$6([+$6B[6$6p[U$
Marshrock Threshalisk|(6<[+&6c_'%6f[v%6Q[.%6F[$$6l^C$6v[9$6j[Q$6v[S$6m^{$6#[,$6e^2$6V^c$6f^j$6_^A$6[^V$6[[;$6o[f$6h[D$6u[n$6h[0$
Marticar|,6ZbV$5q^`$3xh2$
Masophet the Black|AEy:F$E{;#$
Master's Training Dummy|P)0,Y%P(7d$
Mathar G'ochar|F/xc)$
Matis the Cruel|G.S.)$
Mature Cavern Crawler|(7TbV$7m_u$
Mature Netherwing Drake|.(NNt'(mOV%(rO-%(JOC$(fP2$(SOk$(:Nx$(aNY$(JNc$(vO;$(>OD$(JO2$(zOT$(=O3$(RNk$(iOf$
Mature Silkwing|(8lZE&9jZg%:>ZV$9-Z>$9BZf$9^Ze$9xZf$9dZQ$:2Zb$97ZG$9MZ6$9iZF$9FZY$
Maxnar the Ashmaw|-<xb`$
Maxx A. Million Mk. I|P=UWB$
Maxx A. Million Mk. II|P=[WE$
Mekthorg the Wild|J0lS($3hUO$3HUU$1;VD$
Melaris|FPJ8:$
Melaya Tassier|FO,8W$
Melgromm Highmountain|G3EOl$
Merran|F($+Q$
Miihi|F+y[+$
Miiji|F+y[,$
Mine Car|U%ENn$%JNU$
Mini-Electromental Flavor|7:z^d%:{_($:@_&$:n_&$9g^U$:t^w$;#^r$:n^k$
Minion of Gurok|7,FdG%
Minion of Sar'this|F-1Z#$-*Z<$-/Z-$-2Ye$
Mirdoran the Fallen|AFU:9$
Mire Hydra|(2[_A$1d^n$3:b%$3j_.$3eaw$3Yb+$2L^R$36^U$3j_;$3@^b$2}a<$3;a$$43a-$3e`a$1W_C$31_F$2<^T$3G`t$2ya`$3'^S$40aO$2o^S$3@_U$3n`n$3{`t$3b_K$2zaM$1l_O$2.^P$2_^T$3san$4*a^$42a:$2z_E$3Q_Y$3Ib.$2$_M$3X^w$1t^[$3/ar$
Mirvedon|FP(7p$
Misha|):V_u$
Mistbat|(JP90&J^9C%J/8l%Jl8R%JS8v%IS;B%K$;a$Iw9%$Ia;&$J1:t$Ip;$$Ip;g$Is:n$I[;R$If:B$J1;X$JY;a$J@7f$J.7P$J'7l$J8:K$J:9M$J87X$J4:?$
Mistress of Doom|252V%%58V9$
Mmmrrrggglll|FM&<U$
Mo'arg Doomsmith|2=bTM%=9T5$<yT&$=.TX$
Mo'arg Engineer|3.zi-&09h7%0/hB%.bi&%0Nh8$.vhr$.ki9$0Vh2$
Mo'arg Forgefiend|25PTb%53Rx$5CSn$5+Sy$
Mo'arg Master Planner|30Rh>$.ti:$
Mo'arg Overseer|36=R'$6[R&$6,Qe$5tQu$6lQT$6:Q`$6KQP$6DQc$5{R$$
Mo'arg Warp-Master|2?CX2&?(X0%?QX6$?DWw$?:XN$?OX*$
Mo'arg Weaponsmith|2*rU,&+#U5%*nUC%+@Tj$+RU+$+BTt$+CU5$*ZTj$+/Tm$++U%$
Mogor|G2$e=$
Moh|F3nUa$
Mok'Nathal Hunter|G:DZ@'9{ZC':9Z9&:,Z3%9fZ,%:.ZN%:AZK$9yZ8$9wZ,$
Mokthar Grimblade|F*TRg$
Monstrous Kaliri|()HWO'(*UE')RVd%(qW(%)hWK%)8V5%(wU3$)fVs$)RV'$)#W.$)0Vz$)OVT$).WI$)YVI$({VP$(tW9$([VU$(+Ug$)&V3$)TW,$)$UX$(GUD$(XUy$),Ul$
Moongraze Buck|('e+<((p*0((p(u()C(s''o+e')()r')b(a&)R)'&)&)B&'j+N&):)?&)p(T&'Z+.%)%(1%'N+U%)^(p%'c+{%)m)(%*%(L%)G)M%)1*/%(e)-%(t)_%**(k%(S)'%*%(_%'Z+m%(n(g$)9(r$'m+A$)4(T$'K+D$(7+{$(h)h$(1+p$'s+T$(&+Q$&D+w$*3(T$&J+o$(R)h$(S)x$'F*x$'@+9$)C)t$&Y+y$'C*`$(-+-$(7*{$(b*5$(&+A$(o);$&d+X$'x+)$)G)C$*9(2$'Q*z$(v(^$&M+`$'X*o$
Moongraze Stag|('i*:''i+-&&_)u&&M*T&&m*/&'q(}%'/)(%'e)`%'^([%(b(P%&w(w%(/()%&u)e%(M(1%'=(j%'i(O%'Q*<%'y*6%(=(c%&E*D%({((%(R(^%&U*J$'S(m$'F+L$'W+Y$'}(m$&x(e$'{*O$'=(V$&J,4$'7)m$(f)h$('*@$(u(^$&=*b$(q)2$'d*T$';(-$'q(a$(c(-$&w(B$*0(b$'C*R$);),$&^*9$'#)o$)+)j$'b(=$'8)3$(y)y$)&*4$'h*c$'))6$'#([$'>)#$'2(Z$&M*b$&[*k$'N(w$
Morcrush|@>X^A$=TYm$<([$$9N[F$
Morgom|FG57=$
Morgroron|3*SU.$
Morula|F+z[,$
Mountain Gronn|G.bh>$19gV$.wgd$0_ga$
Mounted Neophyte|F.x^e'
Mragesh|(5Xc^$
Muck Spawn|7/fdz'/Peg&/<d}%05e[%/fdm$/3e0$/5eD$.{e($/we1$/>ec$03eJ$0/ek$/Udz$0?eL$0$eb$/(e8$/meQ$
Mudfin Frenzy|(5Fay15taX05rc:.5Pc4.5:c<-5Xah-5wax-5`c#,5Ic%,5*b`+5maN*5CcF*5ia:*5Qa.*53ah)6*ap)5>a5)5WcS)5;aq(5laj(5zaH(5oc.(5tcL(5ec<(5?c0'5=aB'5bav'57a_'5Ycg'5FcS'58b('5daX&5Kad&5aa0&5,bP&5qcX&6,ad&6+aO&5QcK&5Ha*&58aP&5Qas%5vag%6$c3%6&b-%5XcC%5Hcf%5Rc$$5tb'$5IcC$5saA$5kaq$5Bag$5^aQ$52bQ$5Oa9$5_aE$6-b,$5Gd($5pbw$
Mug'gok|F*(_9$
Mugdorg|F:Ia?$
Muheru the Weaver|F6pcs$
Mummified Headhunter|AIc7n*I^8)(Ic7c&IS7p%If7X%Ij8$$Ik8;$Ij80$
Murgurgula|F*$+.$
Murkblood Brute|F/Tg+%
Murkblood Invader|F1=eP&.WgS&
Murkblood Miner|F&'N;1%ENW0%[M8.%HNk-%rMT,%}N+,%9NS+%zNH)%@M5)%lMI)%ZNX(%5MC(%fNQ&%uNU&%QM1%%xMe%&&MY%%ONk$%tN)$%UNb$%dM@$%aM,$%yMr$%mM6$&-My$%4M0$&2N,$%OM($%jNH$%2N5$%+Mb$%1Lz$
Murkblood Putrifier|F/Gfd%/=g)%/[fg$/;ft$
Murkblood Raider|F/bg3(/dfk'/Kg)%/@fi%/ng7%/fg)$/@f{$
Murkblood Scavenger|F/Ify)/Rfl&/lg,&/qf_&/[g.&/bfq%/yg#$
Murkblood Target Dummy|U/5g'$/5fm$/@fY$/3fx$
Mutant Horror|U*@TO&*STY&
Mutated Constrictor|708,D%/r+u%.u,t$06+x$.t,+$/2,H$.c,>$0&,i$.H,5$0G,F$/:,c$0L+`$/:-+$0(,X$0%+w$.I,'$.Z,'$.z,I$/_+j$.d,u$0>,'$/)--$/g+t$
Mutated Owlkin|F'#%)*'?$c('B%t'&m%'&'L%b&'[%W%'[%+%'E%B%'.%-$&p%1$'Y%g$',$z$'7$m$'M%)$'K%T$'a%K$'P%I$
Mutated Root Lasher|7(.&R*(G&C((F&V'(,&A&(9&O%(>&<%'y&M%(7&[$('&<$(S&L$'x&?$
Mutated Tangler|7.m-^%.L-P%/+-o$.9-Z$.9-'$..-<$-e-?$.&-B$
Myst Leecher|(/Z.'&/@.#&/e.O&/a-n%/A..$/J-z$/3.J$/;.7$/g.3$/H.M$0..Q$/w.?$/A.>$
Myst Spinner|(/S.H&0).E&/6.@%/o.=%/X-i%/S-w%0&.W%/9.R$/x.G$/U.Q$/=./$/K.%$
Naberius|B;6RG$
Nadja|F<mW0$
Nagrand Target Dummy|P0RcU$,dc[$
Nakodu|F.1[s$
Naphthal'ar|(.xZ5$
Natasha|F<K^=$
Nazzivus Felsworn|2-0,t',n,f&,u-+%-$,G%-@-#%-(,U%,w,l$
Nazzivus Rogue|2-2,[(,},B',p-1%,z-$$-H,Q$-L,y$-1,n$-;,s$,i,{$,f,R$-8,L$
Nazzivus Satyr|2-L-(%-.,a%-@,O%-,,Q$-$,k$,}-2$-3,?$-D,t$,},I$,o,m$-4,t$,l-,$
Nazzivus Summoner|2-E,E&,w,l&-&,K&-4,E%,w,}$-+-/$-L,{$-,,<$-<,[$
Neii|F(H+E$
Neophyte Combatant|F.W_I).P_X)
Neophyte Nemarn|F/#_&$.Q^}$
Nerubis Centurion|AFb:3&Fe;.&F5:<&FA;.&F4;'%Ep:q%F';+%F+:`%F+:A$Ff:A$F.:2$Fn::$Eq;'$Et:Q$FT:'$E}:9$Ep:>$
Nerubis Guard|AJw7l.Jz86+JQ8*+K-7M'JY7n'Ju8#'Jm8@'Jl7i&K173&Jg8'&K57C%Jy76%JI81$K-7/$K,7?$Ju7?$Jv7H$JS8:$
Nestlewood Owlkin|F&y$}&'E%t%'4$q$'L%?$'U%l$&j%+$&o$z$'H%_$'U%W$'`%N$'U%-$'@$^$&r%2$'-%+$
Netharel|G)(M}$
Nether Anomaly|U<ORu+:YTE)<0X9(<`S@&:XSe&<GS2%<hS%%<=Rn%<:X,$<ZRb$
Nether Beast|U;MS:>;RSI0;?Si.<eS$-<<R@+;1S:*<XSW);MSc';DS3&;AS7%;RS[%<SSM$
Nether Dragon|-?$Po$?KP`$?>Q8$
Nether Drake|-?OPf%?xQD$?mPc$?@Q8$?BPW$?eQ:$>uPj$?SQ#$?4PW$?ZPb$?JPr$?9Pc$?*Pc$?oPs$?LPR$?/Q#$?RQ9$?0Q1$?%Q$$?gPW$>qPs$?BP}$?BPl$?cPi$
Nether Ray|(;uU-%={WZ$=jV0$=VWx$=fUq$;dVi$=}XJ$=VX/$<lWZ$;pU>$<,U<$<IY?$=0W#$=2U'$;qW5$</US$=JX9$=,V=$
Nether Technician|F=_X{,=[Y.'
Nethergarde Infantry|F2)TN+1qT@%2<R&%3<Ob%2,T3$30R{$
Netherhound|22hQd&4<Qy%3yQj%30Qn%3^R2%4XQZ%3QR8$2TR+$3dR'$4SQo$4=Qg$2^R$$3<Q}$3tR9$42R0$2ZQt$3&QY$3YQy$4/Q`$4/QG$2KR0$2HR$$
Nethermine Burster|U%VN,%%UMp$%kMr$%lN:$%IMz$%GMf$
Nethermine Flayer|(%{N))%pML(&(NA(%wNS'%PM4'&-N/&%{MZ&%cM`&%_M2%&*M}$%oMW$&2N:$%lNV$%zMu$%PM($%yMi$%nM6$%`M?$%lNd$%ZMc$
Nethermine Ravager|(%aM;)%sNU(&(N.'%@M7&%}MY&%yMn&&%NH%%OM.%%lMW%&)N$$&*N;$%kNe$%`M,$&6N;$%pMI$
Netherock|=;6W&$
Netherskate|('ENO%'=N($'PNb$'_NU$'CN3$+SMN$
Netherstorm Agent|G<JW@%<sW7%<YWF%<bW&%<dW:$
Netherweb Victim|U)4Xl()'Xh$)+Xv$)=Xv$)BXm$(pY+$(xXm$(wY$$
Nethrandamus|./^ge$
Newly Crafted Infernal|2*=S0%)xR}$
Nexus-King Salhadaar|G?)Sp$
Nibblet|((R+($
Night Elf Corpse|FI68'(I.7y$
Nightmare Imp|27vcV'7nc7&7`c,%7mca%7pc0$
Nightstalker|()U*q(+C)E&)A*o&+8*F&)a)q&+[)G&)**T%*v*g%)y)N%)y)n%*'*t%*2*&%*}*#%*R*m%({*`%)y**%*L*.%)b+$%*x)&%)-*<%)G*f$+=)X$*k*n$*Y*_$*{)o$*1*G$*,*>$)@+)$)W*'$)k*j$)j*W$)m)}$)u*D$)L*0$)G*S$+N)p$)@*&$*s*;$)C*=$+A)m$+H*<$+K)8$)h*?$)S*A$)a)Q$)0*t$*2*Y$+:**$*}*I$*H)5$+M)a$){)-$*8)4$
Nimrida|2Os8$$
Noko Moonwhisper|F<H^=$
Nova|FQz:>$
Novice Ranger|FO+9;$
Nuramoc|*=CR3$A^Vd$<'U*$
Nurse Judith|F3$OT$
Off-Duty Engineer|F<kW6$
Ogri'la Peacekeeper|G:NcJ&:gcA&:ocU%:ecY$
Ogri'la Storyteller|F:QcR$
Okrek|J)yX.$.lX$$/GY>$,h^5$
Old Whitebark|7KU;,$
Olirea|FO@7v$
Olodam Farhollow|F-S^W$
Operations Officer|F3(OZ$
Oran Blusterbrew|F(_S$$
Orc Ancestor|U,(fJ(,?fI'
Orc Refugee|F,([.%/0[[$.Y[X$
Orebor Harborage Defender|G6bce'6vcx%7(bv%6vc^$
Orgrimmar Grunt|G3COr)
Orgrimmar Peon|F3UOT+
Orgrimmar Shaman|G3COr(
Oronu the Elder|F++On$
Ortor of Murkblood|F/eg2$
Outraged Raven's Wood Sapling|7<B^N&=Ac%&<N^j&<S_,$
Overlord Gorefist|F8lg($
Overmaster Grindgarr|2?hX+$
Overmine Flayer|(%;MO$%@M/$%mM/$%gMq$%9LT$&/NA$%3Lx$%ELO$%aLP$&(MD$&(Mn$%zN9$%ON_$%RML$%<Lq$%CM^$
Overseer Athanel|F<?Ro$
Overseer Azarad|2?CX3$
Overseer Ripsaw|2*rU)$
Overseer Theredis|F<*XU$
Overworked Nag|FG;7;%
Pack Mule|(&c)V$
Painmistress Gabrissa|2)TTE$
Parched Hydra|(5f[l%5Z^,%5l^E%5;^F$5s[v$5L[h$6+^F$5a[y$6:^8$5@[N$50^3$5'[t$5H[r$
Parnis|FOG8A$
Peacekeeper Jadaar|F//[E$
Peasant Refugee|F.V[Y(.X[J$.7[q$.3[f$.e^?$
Peasant Worker|U3+OW*
Pentatharon|2;qUY$
Peon Bolgar|F08SK$
Peon Overseer|F3TOT%
Phantasmal Seeker|AHk<//HN;n*H4<5%Hc;u%Ho<8$HM<-$Hs;o$
Phantasmal Watcher|AI=:%%Id:)$I4:1$I&:0$
Phase Hunter|(?rWy&<_Y.%>1X*%=iUy%>)WZ%>iXS%>)Uy%>wXb%<rXJ$<{Uw$<@UI$>sXL$=#V+$?;Xm$;gU7$=SUb$>9Vn$>)Ul$<fXQ$<YTj$<?TP$>:Wg$<jXw$=$XD$=DX:$<vU)$?_WY$?eXa$<0TO$<ZTy$@,XD$?oXR$>$V+$>aX'$<@YD$=JUZ$=MXS$;rTx$>5Uo$;_UA$<eY%$>GW:$>HVk$?SXf$=>Ud$?3Xe$<JY>$=_Ui$>8X6$<0U9$?VW;$<lU$$=2Ty$?(X[$?}X_$>3WS$;hU&$
Phea|F):+b$
Pink Elekk|(+bWq$+UW{$,LYO$+[XI$,?Y9$
Pit Commander|32pQz$
Pit Overlord|3VL8`%UW8P$UJ8`$V98_$
Plaguebone Pillager|AN-9%*NE8}(N68w&Ms9#&N?8n%M`8r%LN9M%Mz9*$N)8n$NJ9/$NQ8t$
Pol Snowhoof|F;(_f$
Practice Dummy|PX79t%
Priest Ennas|FO(8W$
Prophetess Cavrylin|2*AU8$
Protectorate Avenger|F@3Re'
Protectorate Defender|F@3Rf&
Protectorate Regenerator|F@4Rf%
Protectorate Vanguard|F@-Rn%@-S'%@6Rw$@4S3$
Provisioner Nasela|F0=cZ$
Purple Elekk|((j*q$
Purple Ground Rune|UWq9q%
Purple Hawkstrider|(N?7L$
Quartermaster Endarin|F/7^H$
Quartermaster Enuril|F.:[x$
Quartermaster Jaffrey Noreliqe|G/ceB$
Quel'dorei Ghost|AJU;#)JV;6'JL;O&JT;C$JL;1$Jd;A$JZ;M$Je;U$Jn;N$Je;5$
Quel'dorei Magewraith|A%y-v$*H*p$%d.#$*p*t$
Quel'dorei Wraith|AJU;$(JJ;=(JW;4'Jc;I%JZ;=$JJ;+$JR;U$JB;M$Je;-$
Quelis|FO;84$
Quilbeast|(:?Z9&
Quillfang Ravager|(1jY@%21Y2$1qY'$1@Y=$1eY5$
Quillfang Skitterer|(2:Y:&2'Y@&1RY3%1aY-%1^Y?%1pY,$1uYD$1oY9$1SY($1@Y($1zY1$
Ragar|F9nZ+$
Ragestone Threshalisk|(4JhX%4WhU$5Xgu$4)hF$42hX$3whH$5@h4$5Ph#$3dhM$4xhT$58h<$4thD$4ghV$6&h.$4<h`$4Gh?$5ah3$5sh)$5.hD$5/hT$
Ragestone Trampler|(5%h^$4oh_$4^h^$4LhN$4_hM$5Oh3$3lhS$4)hM$5%hM$5lh,$5'h>$5cg}$58hM$5Hh-$4phO$5Yh,$4;hM$5lgu$
Raging Colossus|=43ZY&4MZV%4NZB%3eZ'$4AZl$4NZ5$4`Z;$4+Z*$46Z+$4$ZT$4<Yr$3dYr$3dZK$3mZ9$4.Zf$3mYa$4UZ%$4JYo$4,YS$3vYq$4MZ)$3yZG$3uZ)$3qZW$4^ZJ$4;Z5$4,ZN$4BY_$4_ZZ$4-Yu$4#Y`$
Raging Fire-Soul|71caF(1vaK'1naY%2$a?%23a:$1Za;$2,aR$24aJ$
Rajah Haghazed|G3#`E$
Rajis Fyashe|G5^`D$
Rarthein|FO;8=$
Rashere Pridehoof|F<U^6$
Rathin|FOj8>$
Ravager Specimen|(*m(e(+,(m(+#([(*O(['*a(X&*G(g&+6(c&*F(P&*m(N%+=(o%+8(v%*Y(d$*Y(R$*A([$*u(m$*d(m$+;([$*B(K$*I(C$
Raven's Wood Leafbeard|7=ebZ%=Sc>%=cb2$=Mbr$=Pbc$=3cA$=Yax$=ObA$>$b$$=YbY$=Xab$=bb>$=acI$
Raven's Wood Stonebark|8=LbE$>Bb6$=hc:$
Ravening Apparition|AIh7$$J16p$J)6w$J175$JZ7.$Iz7%$JJ7/$J)7.$JB75$
Ravenous Flayer|F,?Oy&,VPU%,`Oo%,pO`$,OOn$,oOu$,gPl$,qP4$,^PD$,jPO$,uPI$,hP%$,fP7$,NOx$,_Pe$,^P$$
Ravenous Flayer Matriarch|G,<P&$
Ravenous Windroc|(-yd8(-jdR&-TdD&-Rd'&-ocv%-id)%-yd[%-IdH$-ed?$.0e)$.@e<$.#d#$-[d6$.9e.$-sce$.Je3$-Ld6$.#dz$-Pcv$./ds$.&dl$
Raving Owlbeast|F%*-B%%_-6%%e-b$%t-^$%}-3$%8-R$%f-&$%>-i$%f-p$&$-N$%:-F$&)-#$%H-S$%d-Q$
Razaani Nexus Stalker|F<1[V&<([K%;m[g%<H[[$<I[K$<)[k$
Razaani Raider|F<8[`%<%[L%<+[l%;x[j$<4[J$;^[c$;w[Y$;g[l$
Razaani Spell-Thief|F<3[U$<-[i$<$[I$
Razia|FPO89$
Razorfang Hatchling|(/2W`(/vVC(/lVs(0#VW(/^W('/RVo&/AW.&/;WI&0/VE&/RW4%/KV{%/XWC%/iVU%/3WO$/oV_$/_V_$/LWX$
Razorfang Ravager|(/BW#%/2WO%/[WE%/MWY$/gW($0.VC$/PVl$/pVA$/rVs$
Razorsaw|25/R}$
Razorthorn Flayer|F/pWv&0,Wc&0gYk%0@Y@%/tXM$1%Z#$/wXk$0TYm$0.Y.$/mX?$0KY^$
Razorthorn Ravager|(0DYE*/nX$*0(W`'/zWv&/vXe&/sX:&0RYe&0dYf&/hX@&0_Ys&0UYR&/wWc%04WS%/iX,$/jWu$0:Y<$0EYQ$0&Wj$0%WS$
Recovering Pilgrim|F21X['
Red Crystal Bunny|U''&v$
Red Hawkstrider|(N?7K$
Redeemed Avian|(/B^8&+x[1%
Refugee Child|F/E[x&.f[I$
Refugee Kid|F/J[q&.C[O&.V[D&.j[X%
Rema|(8q_w$
Remnant of Corruption|U)kR*$
Remnant of Greed|U)pR*$
Remnant of Hate|U)qR&$
Remnant of Malice|U)mR%$
Remnant of Pride|U)nR*$
Restless Spirit of Earth|7):&m')E&q%)6&d$
Reth'hedron the Subduer|3/qj>$
Rhonsus|A:SRW$
Ricole Nichie|A/,[F$
Ridgespine Horror|(<cZy$<u[+$=C[6$
Ridgespine Stalker|(:q[n%:,[G$9<[?$;8[X$9E[?$;M[P$9{[D$;W[g$9j^p$;N[i$9-[J$
Rip-Blade Ravager|(9a^w':0^}&9M^y%9=^o%:(^c%>7Zb$9o^c$:$_%$9p^{$9z_.$9b^f$9x^u$
Ripfang Lynx|(=PU:&=vUQ&>2UJ%=XUD%=sUE$>%UU$>@T}$>;Tp$>AU=$=^UP$=hU8$=gUI$>)U@$>HU5$=`U*$
Ripp|(1)RJ$
Risen Creeper|AIy9z'JM9h&J79u&JK9s$
Risen Hungerer|AIX:(*Hu:-'IK:(%I-:2%I>:+%ID9{$He:2$HS:9$I1:'$
Risen Stalker|AG{:2&G4:;%H?:.%GZ:6%H5:8%Gg:(%GI:C%H*:1$Gh:9$GB:8$
Rocknail Flayer|F(8OO$(zNt$(,Nm$(aNh$(@Nw$(LO?$(^O[$
Rocknail Ripper|F(tNv)(YOX'(kNh'(UNW&(1O&&(9OG&(ENu&(.Nh&(POB%(cNc$(bNu$
Rogue Voidwalker|20,U/%0<U+%/}UF$/wV+$0-Ty$0+UU$/uUO$0=U`$0(Up$04UH$
Root Thresher|7)i)T(*6*3()8*V&+R)V&)s*B&+'*`&)6*H&+3*U%)v*X%+K*.%)N+*%)^*L%*&)4%*h*n%)>+%%+>*>%)R)w%)t*x%+')1%*N)9%*')v%)q+)%)=*;%*=*Q%++)_%+Q)=%)^*}%*@*;%)2*8%)E*W$)h*$$*&*I$*>*n$*C)#$)z*m$*I*e$)g)i$+M)$$*))j$)L*0$*X*s$*y*S$+)*M$*u*%$+&)M$+()q$*B)0$)1+'$*p*>$)X*X$)B*s$)q)h$+_)L$+^)7$*/*o$*J*Q$)N*Q$
Root Trapper|7'p*S'(?(V''0(t'&O)w'(O(@&(p(2&&K*A&&Y*B%&;*Q%(&*.%'_*K%'^*'%(2(5%(#*?%&v),%'t*&%&w(R%(^(P%'b)n%&U*%$'%)$$(x'L$(f(B$'/(S$'_(*$'5(B$'O*A$'W(b$&a)o$&b*^$'E)V$(#*L$'-(b$&x(c$'k*7$&S*6$(=(;$&T*X$'<)8$'l(.$(1*H$(A()$'c(6$'Y)W$&`*m$';(M$'G(N$'V*7$'H(o$'@*J$'C)+$'k(p$'E(x$'i(R$'%)s$'?*_$'I()$'y)i$(T'O$'h*g$
Rotlimb Cannibal|AM{8{(Mb9#&Ml8u%MV8y$Mf9.$LO9M$
Rotlimb Marauder|ALg8c'Kn8t&L*8m&LW8f%LN8l%M:9%%KR9,%K69F%M08f%Lz8u%Kb8o$L58v$Ls8L$L@8o$KG9H$K;9P$Ld8u$ML9%$M/8w$
Rotting Crawler|(GP<K$Hs<O$HH<V$G[<E$
Rotting Forest-Rager|7,;Z`$+yYG$)[VS$+6Xq$)zXf$(sYC$
Royal Blue Flutterer|(/3,t&/t+c%.e,-%.m,e%.>,4$.C+y$0<,E$/9-8$.N,N$.',+$0F,+$.e,L$
Royal Guard|GPJ8e+PB8d$
Royal Teromoth|(-_[c%-pW*%-9VE$-'X:$-$Vc$,tW{$-BX($-vWJ$,sWY$-ZX8$-xV$$,xVH$-'W)$,EV0$-SV{$,c[h$,o[_$-LXT$-mV3$-_X+$-2[b$.XWN$-F^'$,aWH$,FWg$-_Vv$-,[i$-&Wu$-$X,$-4[N$-lVd$,YV'$-bVJ$-{X6$,/WY$-KW4$
Ru'zah|F,VYP$
Rumatu|F4iXm$
Rumbling Earth-Heart|72+ao$2%a_$2=aC$1Iaw$1Iag$1Sap$1Can$19ah$1IaL$1[ae$
Rungor|F,OYG$
Ruogo|F+{[,$
Ruuan Weald Basilisk|(=3[y'=8[s$
Ruuan Weald Sister|G<W^@$<c^;$<K^2$<F^F$<[^L$
Ruuan'ok Cloudgazer|F=4[m&=?^$&=+[q$=D[n$
Ruuan'ok Matriarch|F=6[r$
Ruuan'ok Ravenguard|F=D[w&=H[l%=)[{$=7^'$=,[l$=8[t$
Ruuan'ok Skyfury|F=T[w&<{[q&=&^+$=I^.$
Ruul the Darkener|G)COn$
Sa'rah|F2^cv$
Sailor Melinan|FM2:t$
Samuro|GO%7w$
Sanctum Defender|F(MOl-
Sassa Weldwell|F9N^K$
Sayari|F)5,4$
Scalded Basilisk|(>8ZV$>%Zt$=x[#$=}Zg$B;Z}$>hZf$>LZ@$>TZ:$
Scalewing Serpent|(8{[?&9Q[A%;#^E$:7[E$9/[?$;<[c$9e[O$9j[G$;D[o$:=[Y$97[G$9`[=$9t[O$9F[F$:_[`$:u[V$;4^($
Scarab Bunny|U09SR$
Scorch Imp|2>FZp%>3Zg%>M[#%>/Zx$>%Zn$>`[#$>aZX$>aZl$>8[$$
Scorchshell Pincer|(+ON)%+NN=%+`Mj$+DMi$+UNE$+SMT$
Scorpid Bonecrawler|(*p^L&)r^4%*3^#%+IZ7%*%^+$+B[n$+U[<$+D^)$*n^:$+^[g$+`ZZ$*}[p$+_[,$+cZO$+QZP$+N[r$*J^&$+)^1$+oZT$+5^F$+F[`$+bYr$*S^1$+V^?$+nZc$*q^+$*k^T$*c[n$,'Zc$+B^;$*{^%$
Scrap Reaver X6000|Q<oVH$
Scrapped Fel Reaver|Q;8X/$
Screeching Spirit|A+6^g%+i^V%++^{$+?^a$+g^a$+R^b$+9^u$+J^j$+/^q$
Scribe Saalyn|F/6^F$
Scribe Veredis|F.;[z$
Scryer Arcanist|F-c^Q*-R^V&-v^D%-Z^[$.(^E$
Scryer Guardian|V(IOy-(CP)%(;O{$(IP4$
Scryer Retainer|F<jW<'.(^E%.>^@%-f^I$-v^D$
Scryer Vault Guardian|7.D[v$.>^($
Scythetooth Raptor|(BITw&B9Tj%A}U*%B.Tp%B8U0$BUU.$BCUB$BaU'$BUT}$B9U?$B0U+$B4UI$
Searing Elemental|7>LZw'>ZZw&>XZL&>PZd%><Zr%>dZy$>+Za$
Seasoned Magister|F)sNE))wN6%
Seasoned Vindicator|V<hW:'
Seeping Sludge|U>WR7'>lRA'?5Qo&?;Ru&>}R:%?(Ra%?:R(%?>Rf$?AS4$?JS/$?DR5$?>Qt$?TRG$
Sentinel Infiltrator|FGG8?,GR88&GE8L&G88I&GW8F%GW8S%G?88$GH82$
Sentinel Leader|FJ_:C$
Sentinel Spy|FJa:@*J^:0(JN:9'JZ:O%Jk:G%JJ:@$
Severed Defender|A:8Rm&:8R{%:2S6%:JRv$:VRp$:_R}$
Severed Spirit|A:ARx':)S'':YRt&:3S5&:.Rp&:^Re&:?Rg%:OR}$:LRe$
Sha'tar Vindicator|V)D^+()A[I%,4[/%)B[5$+q[0$,&[B$
Shadow Council Felsworn|F,3S;',;Rc',OT<',PT,&,5S^&,GR[%,?Si%,USx%,HT%$,4S'$,,S-$
Shadow Council Warlock|F*IU0**PU<'*>U;%*BU,$
Shadow Council Zealot|F,.S1&,2SW&,BR[%,=Sm%,TT=%,4SF%,/Sj$,NT'$,6S+$,CRn$,:RQ$,JT8$,7Rf$
Shadow Serpent|(,:Nk%,<N2$,sQR$+YMh$+SM@$-1Qe$->QT$+MMj$+VNL$+EN#$+DNH$,4NF$-.QK$,#N?$+TMY$,$NK$,=O4$+bND$+nN=$,)Nd$,0O0$-@Qc$+NNV$+MN1$-8Qo$,7O>$-$Q=$-,Qn$,$N5$,5NP$,7N)$,.Nr$,2NZ$+FM0$+8MK$,CN@$+DMP$
Shadowhoof Summoner|2)vMn%*,Ms%)hMs%
Shadowlord Deathwail|G*sML$
Shadowmoon Chosen|F*RMW**lMe'*WN%&*uMM%*iN)$*aMp$*AMs$*CM_$*nMy$
Shadowmoon Darkweaver|F*uN$'*MMQ%*sMP%*eMu%*MMd%*zMs$*AMr$*bMM$*AN,$*AMX$*pMm$*iNC$*WMr$*iN*$
Shadowmoon Eye of Kilrogg|U*4NF$*pN#$*;Mh$*_N6$*`Mf$*vMq$*FMh$*DN4$*WN,$*SMz$
Shadowmoon Harbinger|A(LS45(_Rs)(JR{((pS#&)/R{&(DS9%(dRg%(mS1%)1Ri%)0S.%(vRg%(pRW%(IRv$(eS$$(pRr$(aRJ$
Shadowmoon Peon|F+2Si++WSw&+HSw%+IT:%+'Sp%+[T+$+ZT@$
Shadowmoon Scout|F+4TE2*uT$1*uSJ1+OTM/*rT7,+&Ss++&SU++.T9)*qSZ)*dS`)+)Sm'*mT,&*lSR&+,SI&+DTE&*lSv&*mSB&+ETV&*mT<%+#SB%*vSm%
Shadowmoon Slayer|F*AMi.*KN/+*>My)*bN/)*CMN)*qMs)*5NC)*oN.(*QMn(*`Mu'*=MY&*aNB&*=N)%*NN=%*ZMf%*WML%*yN(%*`MX%*QMx$*ANC$*NND$
Shadowmoon Soulstealer|G*mMV&
Shadowmoon Zealot|A+3T(*+UT')+HSu(+dT>'+@Sp&+1Sv%+1Sd%+HT<%+kT2%+QSs$+(T+$+QT5$+?T2$+ZSv$+-T4$+2Sn$+:SW$
Shadowpine Catlord|FFu7m'H+7G&Gv7B&GJ7_&G+7x&GB7v&Fl7y%H87B%G;7j%Gj7T%Fx7d$F_7c$FP7V$Fw8($Gv7U$G57^$H?77$HB7G$H:7P$
Shadowpine Headhunter|FHf6c)I-62'I/6L'I*6[%I:6B%Hh6S%Hx6Q%He6n$I>6L$HZ6X$IH62$IE6S$I:67$
Shadowpine Hexxer|FHG7<&GB7f%Fj7l%FQ7X%G.7j$FZ7b$G$7f$H&7A$Gs7F$GG7{$H27W$GO7j$Fh8)$G{7W$Fx7z$G07^$
Shadowpine Oracle|FJ&8J'Ie7N&IP7q%Ii8G%Ir8A$Is7E$
Shadowpine Ripper|FJu6Q(Jn6f'Jg6Q%Jw6H$Je6o$
Shadowpine Shadowcaster|FI)65%Hb6d%I66,$I%6O$I<6=$I$6B$Hs6R$
Shadowpine Witch|FJc6e'Jp6^%Jj6L%Jm6o$J[6o$
Shadowsworn Drakonid|.*FN#$*^MW$*LNF$*`Mo$*CMZ$*cN8$
Shadowwing Owl|(,&U[(+xUB',)Uj&+bUf%+VUk%,'UM$,4Ug$
Shadowy Hunter|F-7Zm$-(Z[$
Shalassi Oracle|F*(X=))rX7(*%X-%*>XC%*GX-%)pX-$)fX:$
Shalassi Talonguard|F*AXE')fXQ%*IX-%*%X0%*MXF$*SX3$*1X:$)iXB$*=X1$
Shaleskin Flayer|F=WX7&<tW}&;ZVR&=YX&%=jW^%=CX&%;}Vj%<EWT%=7Vy$=2Wm$<0WM$<9WS$<vWW$;hW,$>#W{$;nVq$<7WG$<rV0$=/X/$=KWr$=6W2$<sWf$;oVg$=,WW$;vV{$;UVo$;_V9$=5Wz$=@Wm$=&W$$=#WK$<fU{$=&X($;JVB$=$V9$;_V`$<@Wl$=1W'$=*Wt$<uX5$<WV@$
Shard-Hide Boar|2?^Zo$?3Zc$?/[Q$?TZw$?[Z_$?MZq$?LZV$?U[/$?Z[=$?3[B$?^[M$?FZe$?M[P$?=ZT$?<Zu$?-Zv$?^ZO$?:[d$?@[6$?e[%$?B[N$?,[5$?E['$?4ZP$?b[/$?L[?$
Sharth Voldoun|F-SUT$
Shattered Hand Acolyte|F4)Un%40U}%3lU`$3bUT$27U}$
Shattered Hand Berserker|F0kUx'0{U}'0uUr&23V&&37UC%4/U}%4)Un%3-UF$1>VA$1eV+$3pU_$2wUB$2mU@$
Shattered Hand Captain|F3CUT'3EU=%3HTL%3NUQ$2hUP$3,Tt$3IU)$3>Ss$3IT($3OSc$2xU4$36T=$
Shattered Hand Grenadier|F2EUi$1cV+$2/V,$
Shattered Hand Grunt|F3ET$'3?U7'3ESd&3EUN&37U)&3)Tz&3ATM&3&U7&3HSO%2}UJ%3BT7%31Tn$30U3$3JTz$3=Tc$3JU-$2nUI$
Shattered Hand Guard|F1kV7+2UUk+13V9*1KV=)24Ut(24V*(4%Uy'3lUW'46Ui&2$V4&1&V3%2+V#%3aUK%1@VJ%3}Up$2>V$$2JUa$3vUd$1LVM$3{V,$4BUu$2QUO$1UV8$43U}$
Shattered Hand Mage|F1AVA&3[UW$4*Uq$3pUb$24V#$
Shattered Hand Neophyte|F3=Sv$37TY$39TA$3)Tr$2hUI$2vU7$3QUP$3KS}$3FU=$
Shattered Hand Warlock|F3PSc%3NUW$2zU0$2cUP$34T_$3NUM$3KT-$3>Sp$3FTL$39T7$
Shattered Rumbler|7+Bek(,GgZ'+kb1&,}gM&+UeR&+hbF&+`ft&+egC&,Ugr&+Hbz%,*d+%+ibT%+Hf$%+ZbS%-GgS%,Pg}$+WdE$+bbb$+[fK$+zck$+Ybl$+8eV$+Pfc$,-eD$,Je?$+{e5$,Gd>$,ZgQ$,bgk$,igZ$+KfQ$+Uf0$,dd5$->gY$+ddQ$,[d=$,_h)$,bh7$+Yb2$+hbo$,7d($+{e@$+eb;$++c#$+0bo$,/gX$+Rcp$.cge$,7ge$,mgP$+*cS$+hfT$+Web$-;gH$+Nf7$,7gP$+fg'$+Zfi$+Vf>$+Tcd$
Shattered Sun Archmage|GXl8x$
Shattered Sun Bombardier|FWH7p'
Shattered Sun Cleric|F._^9&.p^9%.i^($
Shattered Sun Dragonhawk|)Y%9.$
Shattered Sun Magi|F.Z^3$.p^7$._^<$.h^)$
Shattered Sun Marksman|F.R[u+.E^4+Xf97)Xr9#'Xk9,&X}9-$.[^3$.p^6$.m^,$
Shattered Sun Peacekeeper|GXe96%
Shattered Sun Recruit|FX}9/&
Shattered Sun Sentry|QXc97%
Shattered Sun Trainee|F.{[v3.l[q+
Shattered Sun Veteran|F.}[u$.@^1$
Shattered Sun Warrior|FXl9&,Xf97*Xt91$
Shattrath Refugee|F+}[,'
Shattrath Saul|F/)[J$
Shield of Velen|G(b,A&(T,D%
Shienor Sorcerer|F.bWx&/dY>%.cWi$.KW^$/JYD$/PY*$.eX,$.zWt$/<Y6$
Shienor Talonite|F/;Y?*/lYJ(/TY@'.ZX2'/FY6&.SWo&.FWj&.iWZ&.sWy%/nYX$.HW{$.sWb$.OX,$.VWY$/BY*$
Shienor Wing Guard|F/9Y5(/JY@&.jWu%.NWJ$._Wg$
Shimmerscale Eel|(09Zn(/vZ@%0DZl$0%Zx$0'Zf$07[%$0PZx$03ZZ$0X[#$0F[$$
Shimmerwing Moth|(>)UV&=mTZ&=fUH$=qU&$=`Tp$>EU5$>>Tt$>)Td$=MU8$
Sig Nicious|GO$7x$
Silkwing Larva|(8aZ5(8`ZK'9>ZC&9bZH&9DZV%9qZU%8fZ0$9aZi$9KZg$9PZ@$9,ZC$97Z5$9qZe$9BZ.$9UZ7$8sZG$9}Z[$:)Zc$9BZn$
Silroth|3AMUq$
Siltfin Hunter|F&M-e%$[-Q%*[+%$+7*i$$u-e$*x*}$%v.-$*H*v$**+*$%G..$**+K$%%-w$+3*u$&*-x$%Z.0$
Siltfin Murloc|F*m+*'&$.$&%k.5&*1+%&$R-T&+/*z%$o-P%*R+(%&6-p%$p-k%&*..$%6.&$%O./$&K-o$%.-x$*@++$+<*u$*9+E$$y-x$*1+4$$^-^$+$+%$*@*w$%&-q$%@./$&S-g$$w-_$
Siltfin Oracle|F%P.5&%c..&*8+4&*F+&&&2.&&$N-P%&C-k%+9*m%*0++$%@.5$%7..$&*-p$$_-U$$q-`$&L-_$*:+M$%'.%$+,+$$$T-[$*Z+,$*d+%$&#./$$x-o$*2+F$+#++$
Silvermoon Apprentice|FNA86(
Silvermoon Citizen|FO+8V)
Silvermoon Dragonhawk|)IZ9P%Nb8F%
Silvermoon Farstrider|FP+7f$
Silvermoon Magister|FO+8V&3WOO%
Silvermoon Ranger|FP%7e&P:7`$
Sirigna'no|2Ob8Z$
Sironas|3.V.m$
Sister of Grief|25=S.'55S;%5*S$%5RTi%50S,$5BTl$5<TT$5HTN$5TT^$5fTY$54Ro$5IR{$
Sister of Torment Image|V.z[H$
Sixx|F)-,H$
Skeletal Ravager|AU08XDV88`:VL8a6Vd8f6Uk8b5Vk8H4UI8_4UP8N2U58k1Uz8`-U^8`)U`8D'V-8a&U#8V&UW8f&T}8P%UF8F%Ts8q%U`8u%V@8Y$UC8c$V>8h$U+8p$U>8K$UM8w$
Skeletal Stallion|A;>Rk%:{Rl%
Skethyl Owl|A+FRQ'+1Rg&+AS@&(AR4%+5S3%+-Rs$+6Rb$(oR*$(FQv$+MRj$(ZR%$+DSJ$+WRr$+TRM$+KS8$(-Qu$+6Rx$(6R($(VR<$
Skettis Eviscerator|F)'W9%(RV+%)[VB%),V5%(iUr%(yUX%)SV0%)-VD$)WWO$(fU^$(bV#$)KWU$)_WB$)/VS$
Skettis Kaliri|()`WC&)+V5%)XWO%)[VB%(iUs%)SV0%(QV(%)'W9%(vUR%(8UW$)jW.$(bV#$(MVE$)-VD$),Vk$(}U[$(4Uj$)/VS$)KWT$(eU^$(:UK$(KUq$
Skettis Outcast|F/B^S(/H^:(/<^C%/4^6%/K^+$
Skettis Refugee|F,#[/%
Skettis Sentinel|F(}UU'(hU>&(vU;$)3V6$)(W6$(OV)$(xU1$({UF$)#WK$)MWT$(lUz$)/VP$(oUE$)aWK$)TV.$(`U`$
Skettis Soulcaller|F(3Uk'(:UJ&)TV5&(zU_&)&V2%(aV-%)[WJ$).V?$)1V,$)LWM$)YW?$(jUs$(kV#$(zW5$
Skettis Surger|7)fW1')@VN'*TVj&*eW5&)eVf&*-Vp&(cVf&)YVT&)LVG%)=V9%*9Vj%(wV=%)nVw%(ZVN%)6V>$)KVA$)GVX$)FW3$(`Vt$(oVF$),VB$(`W.$(UVo$)$W0$)QVg$){Vo$(pW$$(bV@$
Skettis Talonite|F)`WC%)jW/$(KUp$(vUM$(MVE$)lVd$(:UK$),Vk$)XWO$
Skettis Time-Shifter|F(yUT&(TV)%)'WO%(zU;%)/V9%)cWI%))VR%)OWQ%)[VC%)UV2%(kUu%(fUG$(eU_$)$W1$)#UH$
Skettis Windwalker|F)9WL&(FUV&)LWC&)*VY&(4U_%)JV7%(3Uq%)NWU%(dUO%)cWJ%(ZV)$)XV3$([V=$(SUm$(CUI$)$U^$)'V6$(XUT$(EUw$(tV-$(@UA$)0WQ$(KV5$(`Uf$)'V*$(LVJ$)4Vm$(rV7$
Skettis Wing Guard|F)OWR'(IUo'(NV@')UW;'(7U>&(BUG&)8Vh&(oV'&(5UW&)DW@%(KUQ%)BW6$)FWN$)eW.$(`V($*1Vv$(RV1$(5UH$(`UN$)XVA$))Vj$(sU[$)oW)$(ZUb$)vVj$(gV8$({VZ$(9Uj$)9WR$(EVK$)aWH$)/WN$(zV2$)2V,$)FV/$).V8$(CV&$)vVz$(DUZ$(FV/$)fW9$(^V5$)cVT$
Skithian Dreadhawk|F,q^#'-*^)&,n^/$-,[x$,c^8$
Skithian Windripper|F,v^1(-*^-&,j^:%,q^)$,s^B$-#[s$,U^-$
Skittering Crawler|(&J)5)&Z(x)&a(c)&>)H(&_)0''+'['(s'g'&b(P&)4'p&)B(<&&D)W&'_,G&%h+'&&9)`&'C'j&&P)%%&`(@%&q'T%'_,;%%m*L%%e+S%%i+u%&'*B%&b'm%(N'k%(Z'{%'Z'm%'6,J%'*,=%'{,D%(a'l%%b+C%&n'e%&b($%'N,<%(9'n%&>)6$&V)4$%e*x$(i'd$)<'o$)E'a$&d(2$)<'Y$&q'q$)O(;$'?,>$)4'a$)L(E$&4,'$'I,H$
Skraa|F+{[-$
Skreah|F/C^N$
Sky'ree|)(hRx$
Skyguard Handler|F*LW.$
Skyguard Navigator|F*OW/%
Skyguard Nether Ray|(*LW/&;8cR%*LV}$.l[l$
Skyguard Scout|F*FW+&
Skyguard Windcharger|G*JVw);.cV&*DW'%;AcQ%
Slaag|G/B_k$
Slain Auchenai Warrior|U)P[h+)D[O+)E[B')X[v')C[4&)F[l&)d[m%)Q[W%)=[V$)J[/$
Slime-Covered Corpse|F4YVZ$
Smith Gorlunk|F*fN4$
Snowy Gryphon Mount|(([Rm$
Socrethar|3B,Wb$
Son of Corok|='RPM&'gPc$'sPO$'WP^$(9PF$'CP[$(%PM$'zPb$
Soren|F<mW1$
Speaker Mar'grom|J=i[[$8V``$;Ga^$>%_<$
Spearcrafter Otembe|FL`65$
Spellbinder Maryana|F:sT1$
Spellbound Terrorguard|2):MN$)(M[$
Spellreaver Marathelle|F;HSO$
Spindleweb Lurker|(I%;M&I2;/%H6;9%H};0%HI;J%H$;y$Hm;<$H0:{$H4<?$I+:D$Hu:`$I/<2$I7;b$I,;#$I#:Q$I$<5$He;D$Hf;5$Gx;j$I::y$I8<7$I-:S$
Spindleweb Spider|(IR;:%IV;P%Iv:r%Iq:K%Ju;j$J0:T$Ie:s$If;($IT;($JN;a$J8;`$Jv;T$J9:[$J2:e$JB:T$I[;1$Jo;a$J0;E$
Spirit Raven|A+J^^%+2^z$+6^i$+y^_$+X^V$+D^J$*w_%$+T^J$,.^9$
Spirit of Air|7)7&i&)A&p$
Spirit of Fire|7);&o%)I&r$
Spirit of Water|7):&m&
Spirit of the Past|A)mR.1
Spiritcaller Grakosh|F:BZF$
Spiritcaller Roxnak|F:CZC$
Spiritcaller Skrash|F:EZD$
Sporebat|(45`_%4vdg%4'`l$3{b<$2yap$40d4$5Ge.$4KcT$3Gd3$4=aL$3Zcp$45ay$43a^$4KcE$3ta}$5*a)$41d'$4<a:$4Jcu$5$aS$4WcY$3}ck$4x`B$4:aq$3Qd>$35b@$4ndB$3}dF$56`r$4+`u$5?dE$4^`b$3[d4$4=`Q$4Edb$2raW$4$cY$4>c0$4,`Q$2yaM$4^ce$5&d/$3Xb<$4Sd#$
Sporeggar Harvester|F4`fy'
Sporeggar Preserver|G4Zfr'4_g+$4kfx$
Sporeggar Spawn|F3ch))3xgr)3RgY(3Lgr(4%g3(3uga'3ogz&3agq&3Hg?&3Vh3%4#gU%3eg`%3Oh'%3mg3%3qg(%4#gE%3Ygm$3YgQ$3lh3$3vh*$3kgZ$3vg8$3[gb$4*g)$3ogB$
Sporeling Refugee|F/$[[%/<[j$
Sporelok|F0T_1(0t^i(0=_L'0F_C%0m^_$0}_'$0^_<$03_A$
Sporewing|(52^c$
Springpaw Cub|(Qc:G)Q<:x'Q^;C&QO:F%QA:N%Qb:p%QG:?$Ql;<$Qp;G$Qi:S$QT:>$Q%;&$Q6:S$QM;>$QD;6$Qe;*$Ql:^$
Springpaw Lynx|(Q.;.&Qc;a%Po:o%Qt:F%Q1:z%Q9;A%Qc<'%QK::$RA;A$Qk:F$QC;D$Pu:d$Q<:w$P};#$R?;.$RE;8$
Springpaw Stalker|(Pb9a&LO;.%La<@%Pj8W%M>9u%Mo9b%MA:V%M89R%Lb;y$LY;=$M;:'$M<:8$M)9a$NX:'$Q+7l$Q47O$Q@72$Lj:r$N(7/$MI9O$Lc:{$Ma9<$Nb9z$N*8L$Pk7k$M<9`$LM<G$Nb:3$Lb<,$MX7w$Lq:?$N07}$M6:c$Mz9D$M,:V$NG;E$Q(7}$MC:A$Mm:Y$LP<3$LY:0$M4:@$NQ7T$Q08I$QA8)$MK;/$N)7d$Lt:/$M`77$M<:H$MV9H$Q+7/$Nb9l$Lf;2$Mv7E$N87s$Q;7H$M_:n$N@;p$NA;>$
Stabled Bear|(/mc0$
Stabled Boar|(/rc-$
Stabled Kurenai Lion|(,Bc8$
Stabled Kurenai Panther|(,Dc8%
Stabled Panther|(/qc/%
Stabled Raptor|(/nc,$
Stabled Tallstrider|(/oc.$
Starving Bog Lord|<3Wg+$3dh+$4,g;$3Eel$4,g0$3jg<$3ig.$3af4$3Jgk$3Qey$
Starving Fungal Giant|<3gg3&3fga%3Tg7%3Vh'%3dgR$3dfz$3Zgl$4#gY$3Rgc$3ngH$3mgx$3XgI$3Yh4$4%g($3^eb$3wg.$3YfK$3JeW$3xgs$3sgc$3lgk$3Pem$3oh.$
Starving Ghostclaw|(JS8^(JB9+'JM7T&JD7_%JB7O%JF8t%J98D%J'9&%J:9>%Jg9(%JI8c$J[8T$JY8e$JK9P$JO8n$J97z$JX9L$J'9c$J?9X$Je9=$Ho9h$I{96$JT8}$JW9/$
Starving Helboar|20sSY(2lSe'1kR3&22RB&1xRQ%40RH%2nT*%2qSv%41S4%1oSj%0WSV%1:SN%4BRQ%1wR2$4}Sa$2eT2$4CRh$1gRo$1AS6$0TS?$1.SR$2sSV$5%RN$4USc$5:RK$1[R-$4sSd$2iSI$1vRH$0dSL$22Rb$39RU$29S2$2*RT$1-Sc$1MS-$3/R^$2>RO$3{RF$0`Si$4LSr$56RW$4GR{$4iSm$
Station Bot-Jock|F9K^U%9N^H$
Station Guard|F9V^[(9J^X&9A^N$
Station Sharpshooter|F9W^Q$
Station Technician|F9Q^Y,9J^R$9R^M$
Steam Pump Overseer|F5``m%1s_Y$3J`_$5Lf'$
Stillpine Captive|F&v,*&&y+_&'=+i&&w+{%'6+b$')+e$&o+}$&x+j$
Stillpine Defender|F*P)^+*=)c)*J)N%*C)M$*K)r$
Stillpine Defender Corpse|U*U)b**c)a%
Stillpine Hunter|F*L)a'
Stillpine Raider|F+:)?(*w)C'*h)^&+/)H%*;)X%+,)O$*q)S$*})R$*M)x$*G)k$*P)c$*V)o$
Stinkhorn Striker|(-p*:$-A*h$-i*D$.$*0$-'*r$-8*n$-L*^$
Stonebreaker Grunt|F,GY@+,eY4',CY5$
Stonebreaker Peon|F,`Y7',NYI%,hY7$
Stonegazer|).DW9$
Stonescythe Alpha|F1}WR&14XD%2BW/%2JWf%1FWn%1<Wy%1aW_%1fVT$2,Wk$18Va$2/VS$1*X)$1BVx$1YX4$1yVn$12W}$1jW@$25WV$1XW?$25W/$1KVY$1vVP$1WWW$1KX&$1IW($1uW_$1HVg$1TWv$2.Vg$1AWA$0gX'$2(X+$2?WH$1gVt$2NW>$1BWc$1ZVo$1}V_$1<Vn$
Stonescythe Ambusher|F1RWX$0dWy$13Va$1JW8$25Va$
Stonescythe Whelp|F1EX5'1pW^'29Wl'2?W{'2LW''2@WV'1SXI&2QWJ&1kWM&2-W?&2FX*%1wWx%1kWs%1fX$%2%Wc%2*Ww%1SX2%1yW,%1/X2%2NWW%19X*%1eX@%19X9%1JW@%1sX1%26Wu$1eWG$2CWt$1KXI$23Vy$2;W$$4QWJ$2)X3$2DWC$
Stonewing Slayer|AHG;{&HY<*&Ho<&&Hu;i&H`;b&H2<*&HP<6%HC;p$Hw;x$I%;q$Hv</$HH;g$Ho<8$Hd<9$HC</$
Stonewing Tracker|AHL9q&Hb:X&H;9r$Hf:J$HS:d$HC:R$
Storm Rager|71KdD$1uem$0,d%$-ocw$1bee$,qbk$,Ebh$.kd6$+Wcb$03dI$/Qc1$0pdI$.=e/$1nc)$,Rdz$,.e9$0oco$.?cd$-ke;$/YdL$1:eD$
Storming Wind-Ripper|71p`{(2'a0&1ma.$1}`v$1d`{$1Q`u$1[a,$1fa7$2+`k$
Stormspire Nexus-Guard|G?iU5'?wUO%?gU)%@'U`%?uU8$?ZUB$?lUA$
Stormwind Infantry|F2+TM/2)R&'2,T2%3<Oa$
Stormwind Mage|G3:On%
Stormwind Marine|F&O)F%&i)Y%&I)S$
Stormwind Soldier|G3=Os(
Stronglimb Deeproot|78fb-$
Subjugator Shi'aziv|246Qz$
Subjugator Vaz'shir|2,'fJ$
Subjugator Yalqiz|22_Q[$
Subservient Flesh Beast|U@1Ry'
Sulamin|G(AP,$
Summoned Old God|V(/RK$
Summoner Kanthin|F<XS;$
Summoner Skartax|F*QRr$
Summoning Voidstorm|U(/RK$
Sunblade Lookout|FX%8?/
Sundered Rumbler|7;@V0%=FVj%;@Vn%;<XL$;GUc$;FV{$=>VY$;;Y;$;/W.$;hYF$;2XV$;PVe$;EUr$<#W?$;=Xm$;<W.$;TY5$=-VQ$;DY.$;3Vz$
Sundered Shard|7=DW3$;1XL$
Sundered Thunderer|7@5Vr&@fW&%A{U}$@9W'$A6V`$AkUq$AIVW$@.W*$AAV`$@NW&$A'Vn$@tVu$?rW&$
Sunfury Arcanist|F:uTv(:tT3(:QTi(:}U'%:qT@%;3TT%;/Tq%:[Tj$
Sunfury Arch Mage|F:iSd$:8Su$;3TR$:QTe$:>T/$
Sunfury Archer|F;3SS*;FSR*;ESD(;'SF&;:S=%;6SI$
Sunfury Astromancer|F;ZX5$;WXk$<AX3$<[XA$
Sunfury Blood Knight|F?0WC&?+X/%?.W^%?@Wb%?LXQ%>pX1%?-WR$?4Ws$?pX2$?*Wx$
Sunfury Blood Lord|F)/N6$)NNC$)*ND$
Sunfury Bloodwarder|F<$Wx(;vY1(<`Wx(<0X9';sX^&<9Y,&<OX8&<GXC&;uX)&;yXJ&<-Y2%<=X,%;aXq%<5Xv$
Sunfury Bowman|F<MRS(<pS*'<QSO'<hSH&
Sunfury Captain|F<NX:$<-Y2$;uX&$;qX^$;sY/$
Sunfury Centurion|F<ORu)<`SC%<jS&$<FS5$<[R_$
Sunfury Conjurer|F<sRz*<PS;'<lS>&<jS0%
Sunfury Eradicator|F)cNC()5N=()FN@()VN/&)UML&)XMY%)WMr%)DN3$
Sunfury Flamekeeper|F;)SP&;8SN$;HSM$
Sunfury Geologist|F;mX_+;rX$*;nXH*<-Wp);wXQ(<7X>(;iX1';{X@&;}W{&<*X1&;qWk%;cWm%;iXQ$;wXb$<BXC$;zWt$<UXL$
Sunfury Guardsman|F:jT<+:bTb):ZTE&;2TL%;%Tr%:XSf%
Sunfury Magister|F<XXB+;_X2(;UXm(<?X='<>X0%
Sunfury Nethermancer|F?SWn)?9Wp)??WN(?IX2'?GXL&>tW^&?cX,%?HWo$?,Wo$?3WO$?6X?$
Sunfury Protector|F<NS$$<ZRc$
Sunfury Researcher|F:tT^):NSv(:hSm':pSZ&:6T&$
Sunfury Summoner|F)LMq&)IMR%(uMs$
Sunfury Warlock|F)0Mq())MZ$)FML$)9MN$)3M_$
Sunfury Warp-Engineer|F<.Y-+;yXj+;vWh(<@X[&
Sunfury Warp-Master|F<0Ww$<6X:$;pWk$<2Y)$<.Y2$<*X4$;wXU$;xXb$<(XT$;iXE$
Sunhawk Agent|G._.k(.`.7'.P.F&.J.d&.X.=$.m.E$.R.r$.q.S$.@.4$.6.U$.=.N$.E.E$.L.+$
Sunhawk Defender|F.h-o&.&./&.7-s%.C-m$.P-p$.u.&$.5.($.(.B$
Sunhawk Pyromancer|F.)-v&.H-x&.s-s%.0.3$.?-h$...&$.a-y$.^-_$.Z-o$
Sunhawk Reclaimer|F./,F,.&,T'..,e'.;,R&.=,b&..,U$.1,s$.&,s$
Sunhawk Reclaimer Generator|U.:,[&.),Y%.?,P$.&,@$./,l$
Sunhawk Saboteur|G.t.Y'.e.k&.F./&.X.?%.e.9%.E.G%.l.d$.Q.q$.5.V$.L.8$.A.[$
Sunhawk Spy|F/$+X'/'+M&/6+d&.l+S&.p+d%/(+j%/;+[$.w+o$.h+s$/6+R$/1+o$
Sunspring Post Credit Marker|U/`fy$
Sunspring Post Orphan|F0WcU)0RcB&03c5%
Sunspring Post Refugee|F0NcS&0QcB%09c*%0Uc2$0Wc%$
Sunspring Villager|U//fg+/;fV)/dg5(/uff'/hfn&/?fh%/}g%%/BfN$/Ifx$/`fu$/jg+$/Ufl$
Sunstrider Guardian|FQM:Y&PL:F%PX:V%QV:f%
Sunstrider Mana Tap Counter|UQD:U$
Surveyor Candress|F'&&v$
Suspended Terrorguard|26#SJ$5}Sd$60SK$6/Sc$6@S6$
Swamp Gas|U3:b6$4,bG$6vdE$1;^W$5keU$3gew$34ds$4n[K$2U`@$2v^'$3qf#$4)_h$4=_x$5u`v$4(f/$6(eo$4peX$4Jf+$6Re9$5/^K$6LbC$7ReA$1L^e$4&_V$3lcv$3ndh$5b^Z$3Xd2$5,[:$5xfO$2u`7$3-bG$5QdU$3gdr$3icO$6Je2$4Ra>$5KdE$3)g0$5F`t$2T_o$3;e%$3'_o$4Yd($53_^$4E`x$1U^w$3Tc?$3fd.$3[cl$3dc<$4$c&$32^2$5i^:$2k^K$62a4$4v^r$3ucL$2g_b$4@a'$
Swamprat Guard|G4;[`*
Swift Blue Riding Gryphon|((`Rr$
Swift Green Hawkstrider|(N>7K$
Swift Green Riding Gryphon|((YRo$
Swift Green Wind Rider|(+PT8$
Swift Pink Hawkstrider|(N=7L$
Swift Purple Hawkstrider|(N=7L$
Swift Purple Riding Gryphon|((YRp$
Swift Purple Wind Rider|(+NT7$
Swift Red Riding Gryphon|((ZRq$
Swift Red Wind Rider|(+IT6$
Swift Yellow Wind Rider|(+MT5$
Swiftwing Shredder|(<QSn$=HSV$=ERh$=7SB$<oQK$
Sylvanaar Ancient Protector|=9yav$
Sylvanaar Sentinel|F9tau':-b,&9tb4%9xb?%9fb:%9Ub4%
Tagar Spinebreaker|G3RTn$
Tainted Arcane Wraith|7Pr;a&Pb;Y$
Talbuk Doe|(?IUt'@SU#'?OTg&@tTw&?bTg&@DUG&?=U*&?hU{&?EUB&?`TU%?_V7%@9Tp%@9Tz%?RV6%@{Tz$?JUK$@?UA$?nUu$
Talbuk Patriarch|(.naU$-:`z$
Talbuk Sire|(@CUH%?VV6%?:UM$?mUx$@AU'$?;U*$?BTs$?HUD$?cTZ$@)Th$@uTz$?:Ux$?kVD$?HUs$?zT}$?NTd$@STz$@9Tv$
Talbuk Stag|(0.`S)-cal(/'gn'/Sb8'/E`Z'.'bA'/ca%&,1`?&,4af&,Ka}&,Da8&.maT&-E`o&/-`w&-(a^&,Bat%-`a^%-Ea&%,S`%%.Ha)%/QbO%-qbQ%,D`O%-p`Y%-?bq%0,`b%--`o%-QaN%->`b%-ya/%-x`B%/,`N%/{bT%/hbH%-ib:%06`W$0/`H$/cb<$/&a#$.ub#$,PaB$/[bL$-}`9$,+bT$-<a*$/gaz$-<aU$/*`Y$-abg$-$`v$-6b}$-T`c$,ia;$,@aY$/wbf$,ObO$.ubJ$,>`A$.yb0$,ta<$
Talbuk Thorngrazer|(1+dL*/>c/*1.cl)/Xd;(14c[(1Ke>(1_cx'0#d4'1:dw'1Gcu'2%d#'1Kf&'/*d('.Fe^'0idW'1zc:'1^eu'1XcJ'16dU&/id9&1}by&.[cz&/Ico&,>bp&2AfM&/edV&/hcr&1;d@&1lcb&2)e{&/'gp&/Qd)&/Vbb&0xcP&,ObX&1Jc`&+Ucu&0gdK%1gc=%.Qf6%0xd[%1gfF%.des%/3dE%/ad*%1ec-%+`cA%1?d.%0>d>%/vd$%/Vbl%+_d3%-E`q%,mbZ%/gce%.zcc%/+cp%.cd<%+qbm%0<d4%
Talmar|FO&7_$
Talonpriest Ishaal|A)2V=$
Talonpriest Skizzik|A(oV3$
Talonpriest Zellek|A)XVC$
Talonsworn Forest-Rager|8)CW8$(EVY$(bUt$
Talut|(3F^H$
Tame Clefthoof|(9tZ2%:IZA$:5ZI$
Tame Kaliri|(8RbQ%8HbG$
Tanaide|F9jb)$
Tasaldan|G/VeL$
Tatai|FOy8,$
Tavara|F(A(I$
Tavgren's Kodo|(.OZ*$
Tawny Wind Rider|(+LT9$
Tayemba|F4fe*$
Telaari Elekk Rider|G,mc''
Telaari Watcher|G,gc`,,}cX',jcK',Ic6'-Qcn%,5cH%,,cX%,wc@%,mc'%,ecz%,?c^%,dc;%,JcM$,ZcN$
Telhamat Protector|F4AY*(4TY)%
Telredor Guard|G4i_n+4p_c&4b_{%4m`$$
Tender|7Q1;T(Pt;:(Pc;2(P[:z'Q8;K&Pe:^&Q>;`%Pm:}%QL;S%Pz:O%Q@;U$Pr;D$QB;j$Q0:J$Q)::$Pg:P$Q/;>$Q':C$Qc;}$Q-:0$Q::7$QM;q$Qh<0$Pr;,$Q[;h$Q0;o$
Teribus the Cursed|B*EZ$$
Terokkar Forest Ground Shaker Bunny|U*@YG$
Terokkarantula|)(oXT$
Teromoth|(.1Z0'.4Yg&.:ZF&-mYL%.,Zr%.BZ*%.,YA%-iZI%.-Z#$-gZ-$.7Zd$.sY5$-UY2$0K^2$.([&$.EYn$.&Yr$/tYr$.5Yv$.IZ8$-vZ:$/qYd$.aYW$.#Z_$.>Yy$-xYj$./YV$/eZ)$/ZYW$.sYb$-mYe$-rY<$.MY3$
Terric Brightwind|FO+8V$
Terror-Fire Guardian|27xc[$7tcR$7rc2$7nca$7lc:$7`c,$
Terrorclaw|F53fN$
Terrordar the Tormentor|385c1$
Terrorfiend|25CVC&5SVZ%4wVN%4jVo$5'V<$5AV#$40VW$4WVe$55VS$4BW&$5$V#$4&Vd$4KVu$5%Vd$57Vr$4oV^$4^VM$4>VW$5IVj$5)VJ$57Ve$4JVa$49Vm$
Terrorguard|2,NfH',@fI%,`fF$,3fJ$
Terrorguard Protector|2@iV[&@gV.&@PV)%A%VJ%@HV3$@}V1$@GVZ$@PVC$@WV2$@DVL$@}VA$@EV?$
Terrormaster|2*@U'&*UU)%*_U/$*;U>$*NTw$+-Tg$*_UD$*CUH$*{U+$*1U4$+4T{$*TU4$
Tethik|(:?Z<$
Thadok|F,LY@$
Thaelis the Hungerer|FOt9d$
Theine Brightsong|F+YX0$
Theras|G)MMK$
Theremis|GXl8y$
Thistle Lasher|7-#+J'-7++&,`+W&.H*7&,:,Z%,I,H%.4*>%.**i%/,+6%.F*I%/,+I%.4*Z%-J+/%.R+d%-P+>%-s*d%-Y,*%,f+A$-h*^$-n+`$-p*r$-A+@$.F+q$/)*m$-%+3$.t+A$-F*s$.q*}$.Y*:$,S+^$,H+U$-p+q$.O*C$.S+D$,E+e$.N*)$,Q,X$-?+}$,U,-$.^*Y$-_*e$,6+f$-2,-$,e,&$-t+T$.w*t$.c*4$-K+l$.U+p$-b+)$,Z+D$,N+n$,K+z$-X+g$-K,*$-`+6$.w*j$,>,6$,Z,B$,7,-$
Thornfang Ravager|(3([$'3M[@%3QZz%3/[+$2}[2$3[Z[$2xZj$3J[-$3'ZU$2wZt$3C[l$3I[P$3>['$3gZc$3RZe$3)[A$2lZ}$
Thornfang Venomspitter|(3C[U&3VZo%32Z`%32[5$3;[<$3'Zw$36Zl$2lZq$3E[e$3,[C$35[e$2sZh$3-[,$3F[3$3J[D$
Thrallmar Grunt|F4[T?14nTU)0;SR(4HT[(4TT4'40T@'4;TJ%4`Th%4?T;%4bT5$4YT`$3FOa$3uR}$4@Sz$
Thrallmar Marksman|F3tRz'4FTd&3{SI&3EOb%4>T:%
Thrallmar Peon|F4JTL(4PTd&44T;&06SN%4-TD$
Thrallmar Riding Wolf|(45TR+
Thrallmar Wolf Rider|F3tR{'42TA&4XT_$
Threlc|F:c_q$
Thunderlord Clan Sub-Chief|G:O_h%
Thunderlord Dire Wolf|(:$`@%:&`%$9O`=$9F`3$9Y_c$9T_J$97_O$8x_s$8[_w$99_h$9Y`'$:o`G$9-_q$:5`($9m_L$:3_g$8C_{$:C`4$9q`$$
Thunderlord Grunt|G:O_r':s_g&:^_g%:l`+%:y`(%:l_v%:W_s$:N_}$;(_X$:u_X$:x_r$:g_[$
Timber Worg|(-[Zl&-VZP&-T[6%-Y[%%-vZ6%-dY_%-GY*%-pZC$.:Zc$/i['$0a^($.7[*$-nZn$-gYz$.8YP$-eZu$.iY-$/ZYv$/hYu$-nZ&$-i[/$.,[.$/'YI$-A[>$.@Zs$/yZ1$-yZT$-gY4$.lYQ$-fZR$.iY7$/&Y[$/<Yg$
Timber Worg Alpha|(-;X7&-_Ve&,.V1&,wWK%,4VH%-F[v%,fWt%-HW%%-OX>%-ZW/%-wV:%-*[t%,%W/$,R[o$,FV$$+xV:$-dWU$,6Vc$-L[f$-%W4$,sX<$-uVv$,tWf$,4Vm$,MVU$,;VQ$,wV`$,{[i$-1VJ$,>Vz$-OWw$-oWT$,CVq$,OVD$-sW6$,6WK$,%VJ$+rW3$,RWi$-`W&$,dWh$-3[W$-yWQ$,.W&$,AV`$-$V5$-*X4$-M[}$+jV4$-9Wy$-,X)$,,Wk$.;X)$-mVC$.WWJ$.'V($,=WC$.dW?$+xW$$.$WG$
Timberstrider|();)t%'Z+`%&W+_$)y(S$'V+J$(5+=$)()Z$)L(p$(f)p$)4)d$)/(Q$*4(s$(s)1$'Q+.$)4)3$'X+;$)+)E$(t(h$(p(_$&e,6$)G)+$(_*&$(l)?$'q+I$(j*7$)8)($)h(e$({)y$)r(K$*/(^$
Timberstrider Fledgling|((;(`&(I(W%'o*G%'%(_$''(,$'{*N$'7*e$'x*$$(B(%$(N(>$)+'L$'Z*0$(6(F$(J'X$'i(8$'c*T$(6*8$(3(.$'I*J$'l)q$'/(_$&`*3$&O)p$'*)u$&l*2$'U*J$
Time-Lost Skettis High Priest|A(zUU')OWS&)TV0&)%W5&)[VD&)2V:%)'WP%(RV&%(bU_%(5UH%(DU@%(mUx%(sUB$)*V/$)`WH$(MUm$)UWE$(4Uk$
Time-Lost Skettis Reaver|A({UT'(;UF&)%W3&(QV+%)MWS%)0V6%)^VE%)UV0%)dWK%(kUu%)$WM%(aUa%(-UH$(FU@$(uU@$)VWC$(3Um$
Time-Lost Skettis Worshipper|A)VV9%(rUJ%)XW?$(6U`$(6UG$)3WO$(aU@$(PUf$)-V-$(KV=$(LUY$(lUZ$
Tinkerbell|(/,[D$
Tiny Arcane Construct|7P/8C$
Tobin|F(L,+$
Torgos|)+J^q$
Torias|F(M,*$
Tork|F:^cQ$
Torki|F:RcJ$
Tormented Citizen|A:}Ri(;,RP&;$R_$;(Rt$;3Rq$:mRp$;9Rg$
Tormented Soul|A:wRr+;7Rg(;8RL&;(Rt%;$S$%:}Rc%;6RZ$;.RE$;(RS$
Tortured Earth Spirit|7.:bz',zag&.ab1&,f_r%-jbu%,[ak%/(a,%-.c,%.eax%-1cp%-}`r%.Nb(%,Xa}%/R`g$/Va1$.jan$/d`i$07aQ$,hbR$04a0$-Nc-$-n`l$/CaL$-sc#$0&a[$.Way$-_ba$.Hb=$,vav$,caw$/p`N$0CaC$-:cV$.Wb;$.%a$$/G`O$.7`l$03a<$.0bx$.yao$-=a8$/Z`R$-Bc$$,lat$,Y_c$
Toshley Flying Machine|Q9Q^W$
Totem of Spirits|U)dQi$
Trachela|(+wZ:$
Trader Endernor|F-s^*$
Trader Narasu|F,=cK$
Trainee Alcor|FOh7p$
Trainee Firea|FOh7q$
Tranquillien Scout|FI>8,$
Trayanise|FP08C$
Tregla|JLa61$
Trigul|)?C[6$
Trogma|F8`[-$
Trop Rendlimb|F+kT4$
Tunneler|U2:W@%1?XS$23WO$2AW&$2UW'$2LX2$2)Ws$2VWN$2RW_$2VW2$2lW@$24Vv$
Turgore|FGB7B$
Tusker|)-Ae)$
Tuurem Hunter|F-`Xd%.-X;%.OXX$-wX`$-oXS$-zXT$.QXk$-xY+$.NXv$
Tuurem Scavenger|F.6Y(&.:X;&-tXK%.3X[%.EY&$-iY($-aXm$-nXn$-aXQ$.7Xn$.AXO$-QX_$-}XT$
Twilight Serpent|(07i'%0Pi'$0Wim$/_j:$05j+$0Bhq$0.jP$0ci$$0OiZ$0Hhb$0Zi3$0$ix$/gj2$0Ei-$0,jf$0Xhp$0Jj+$06j;$/wjY$
Twinkle|(2BXZ$
Tyrantus|(BRU5$
Tzerak|2,m,V$
Umberhowl|G,*PH$
Umbrafen Eel|(2s^u&2U_&&24_?&2X^k&2u_=&3$^_&2>^d&1z^{&30_0%3>_F%1{_D%2%^`%3-^z%3<^z%2Z_4%3Z_@%3(_<%3L_#%20_5$3+^m$3d_+$2M_6$3;_-$3L^h$2+^m$2h^b$3?_Q$1l^v$3Z_#$2$_4$2`^Z$30^d$2E_%$38^m$24^d$2E^r$32_=$1u^i$1l_7$1b_G$3g_=$3O_S$3R^p$
Umbrafen Oracle|F1K[q'1v[j&1&[e%1`[Q$0t[Q$1h[H$12[e$1^[h$1*[K$
Umbrafen Seer|F1d[T&1q[h%1>[Z%1Z[c$1,[b$1W[p$0}[[$1.[W$2#^($1m^+$1D[p$
Umbrafen Witchdoctor|F0x[U'1O[l$1h[N$
Umbraglow Stinger|(3r`-&3c_t%1P^=%1r^L%3h_Q%44_>$3*^K$1(^B$2t^8$3%_K$3n^e$2f^*$3y_,$1*^Q$5:_t$2#_f$31_V$6J[V$2>[q$6[[g$5{_i$65[?$3e_f$1x[z$5s[0$2a`'$2a`l$6;_,$2>^:$2r`z$3}_=$30_i$1A_L$1i^Z$1S^Y$5s_;$2<_^$2f`S$2<^I$3K_p$3/`0$2_[r$2V^@$2:_}$2M`9$5O_/$2q^Q$1}^A$2U^/$1[_e$
Unbound Ethereal|7>Q`5%>Z_q%>a_S$>r`.$>p_t$>Q_d$>a`2$>h_e$>_`&$>N`#$>S`@$
Uncontrolled Voidwalker|20+Ua%0<U>$0$U+$08V#$0-U0$/nV2$/vV+$/xUb$
Undercity Mage|G3FOn%
Unending Voidwraith|2?oRU%>WR?%>vRE$?<R0$?RRP$?GQS$?2Rh$?+S3$?EQb$
Unleashed Hellion|2X,8{*Wl9+)Wr8o%X$99%X$8[%X#8m$Wd9?$
Unliving Guardian|A*=[Q)*%[B'*0[K%*K[L%*U[Q%)X[:%*9[b%)X[+$*K[W$)h[($*$[i$)k[2$
Unliving Initiate|A*?[P()b[('*U[K&)n[2&)[[6%*([E%*2[N$*P[X$*-[_$)J[H$)J[0$)x[=$)}[u$
Unstable Voidwraith|2?XRV%?%Rq$?.R-$?2Rp$?8RB$?BQ{$?#Qf$>tQy$?,Qs$?+R#$?6RR$?IRd$>zRZ$
Unsuspecting Leafbeard|7<S^S$
Unyielding Footman|A0ZSu*0wT,'0lSz&0TTm&0PTA&0bTM&0KT,%0)T_%/vTH%/vTY%0MSu$0fT?$0+Tj$0nT2$0[T^$0bTi$
Unyielding Knight|A/mTM&0gT5%0VT?%0,Tk$0.TC$0{T?$0PSy$0PTp$0.TS$0mTa$0hTB$
Unyielding Sorcerer|A0HT@&0ITP%0;TB%0QTV$0OTc$0^T5$0TTC$0DT}$0<TQ$0KTu$
Urdak|F,p^$$
Urga'zz|255TP$
Uriku|F,Nc3$
Uylaru|F*FQ6$
Vacillating Voidcaller|21wQ-%1SQ*$1YQ2$0zQ$$0oQ#$1@Q.$0bP}$10Q*$0oPl$
Vaeron Kormar|FO*8U$
Vagabond|F.j[:'.5[Z%
Vagrant|F.j[9(.g[@$.7[Y$
Val'zareq the Conqueror|G'gPc$
Vale Hunter|F(*%n$
Vale Moth|((f&%((f&L'(m%a')%%x'(`&:'({&0&(a%g&(J%4&(}%X%)'%e%(r&?%(p&/%(U%t%'B&.%'L&Y%(h%K%'T&K%)-%u$)$%O$'E&L$($%t$(3&($'I&>$(?&0$(R&E$'q&}$'y%I$'b&R$'F&j$'g%e$'Q&h$(G%z$'}&2$(v%l$'[&p$'p&g$(<%B$'i&o$'s&<$(P&2$'y&^$($&p$'@&Z$'t&P$'g&_$
Valon|F)5,C$
Vampiric Mistbat|(Ic6P'H;9#&HM8v&H99L&It6V%I66s%IW76%I=6f%Hf99%Hz;@%I+;R%H{:y%H*;a%Hq;N%H>9-$H:8p$I:<B$H)8C$G{93$Hi9$$Hm:c$Ho98$H);L$Hw9`$I6:u$H_9-$I&9l$H<81$H>;G$IW6?$H1;j$I.:U$H:<G$Hs:n$I9<'$Ix6I$H8;_$Hv9E$I-:n$I4;N$I&6r$H69=$I-9a$IW6^$I=;$$I4;r$Iq9N$H(8b$G{8I$H`9M$I=<1$I56^$Ia6d$H&;o$Hm9.$H08y$I#9V$I7:A$H3;R$HT9S$
Varedis|G(vMN$
Vazruden the Herald Image|V.w[D$
Vekh|F90[+$
Vekh'nir Dreadhawk|F8{Yy(8fYu'8vYk%8vZm%9&['$91[1$8xZV$96[($
Vekh'nir Keeneye|F8hZ*+9+Z$(8[Yz&8zZ*%
Vekh'nir Matriarch|F9%Ys$8eYl$
Vekh'nir Stormcaller|F8jYl&9#Ym&8`[1%8rY{%8x[#%8qYh$9%ZY$9([/$8mZh$9+[#$8}Zh$
Vengeful Apparition|AJ97.$J)6i$J.7%$JJ6w$J96w$JR7%$Iq6w$JB6p$JA7$$
Vengeful Draenei|A+XY3'+EYR$+NYV$+lYR$+WYD$
Vengeful Husk|A)0Z3&)WZ:%)IZ($)SZK$)MZA$)<Z.$)<Z9$)EZ;$)OZ/$
Venture Co. Gemologist|F'#(4&&r($%
Venture Co. Saboteur|F&v(1('&(:$
Veridian Broodling|A04)i&1E)'%08)N%0w)^%1()8%0^)#%18)D$11(y$0f)f$0b)G$0z)M$0X)?$/p)*$1A(t$14)2$0O(v$0+)?$0$).$0O)j$0q)5$
Veridian Whelp|A02)L%16)T%1%(w%0D)C%0`)m%0V)_$1')@$0q)#$0O)8$0')U$0a)3$/y)3$1()V$0F)q$0P)z$11)=$0>)i$1@)<$0h)a$1Q)<$1F)3$/w)#$0O)G$07);$1L),$0X)M$0F)`$0D)+$12)-$18(w$1')+$0=*'$/w)D$
Veteran Gladiator|FP&7=$
Veynna Dawnstar|F-W^Q$
Vhel'kur|B%JN<$
Vicious Teromoth|(.cYo&/,Yl%/$ZH$.uZ;$.cZ=$.UZ@$.VYf$.oYt$.XZ1$.yYj$
Viggz Shinesparked|F./[j$
Vile Fire-Soul|78Bc;%83c:%8EcL$
Vilewing Chimaera|()bS9$+DOc$)WRE$*^SD$*-T>$
Vim'gol the Vile|G=CYx$
Vinemaster Alamaro|F-K^X$
Vir'aani Arcanist|F,jeQ'-4f5&-WfS&,:g(%,3fN%,-g0%-Ofb$,jet$-HfT$,4g;$-Yff$
Vir'aani Raider|F,8g7(,8fN',fex&,jeL&-Nf_%-/f9%-[fQ%-_f`$-2f.$,Ves$
Void Anomaly|20^+9)0G+>'0X+B$0b+/$0D+-$
Void Conduit|U?7RK$
Void Critter|2-{.E0.+.8+-w.;%
Void Spawner L|U1JP{$1uQ:$0{Ps$/uV*$0,Uc$0-U0$
Void Spawner XL|U?LRj$?DR($/dUE$?OR`$0BPo$
Void Terror|2:-^-$:A^6$
Void Waste|U>{SW'>kSC&?KSJ%?6SD%>tSb$?.S_$>jSR$?@SU$
Voidhunter Yar|6,,fS$
Voidshrieker|2>oQf$?GRp$?NR`$?cRL$?[Ra$?*Rx$?TRh$
Voidspawn|2-6f^'-:f0&-Cep&,.f3%,Xfx%-3g.%,be5%,Deq%+tf$%+pel$,%g.$,/fN$-%g'$-)fn$,le^$,5fY$,zel$,Bfm$-9eZ$,(f<$-_eS$,lfw$-^ek$,Qed$-TeK$,Jfu$-DeM$-3eD$-_ey$,8f)$,/fx$,;eW$,Ie^$,Ig>$,tg/$-Rf%$,@g&$+zec$,(fF$+rf4$,se1$-(fx$-)gF$-*es$
Volatile Mutation|7(k%t('e%n'(u&5'(9&:&(L&0&(>&H%'F&6%(v%Q%(#&f%(T%m%(/%t%(i&B%'U&T%'^&h%(B%R%(*%G%'}&%%(i%g$(L&;$(W&+$(u%}$(0&J$(z%o$('&R$'u&K$'}&:$((%9$)#%c$'i&C$(B&Z$
Vorakem Doomspeaker|65KR{$3dQ{$5>Vg$3#R#$
Wailer|AFT:9&Fi:g%F<9t$F*:`$F@:b$FU:J$FU:e$Fw;#$FD:9$E{:r$F_:Z$Ff:R$F;:s$E{:G$F_:u$
War Horse|(2/TU+
Warboss Nekrogg|F0aUz$
Warbringer Arix'Amal|25_Tc$
Warbringer Razuun|2)cRa$
Warden Icoshock|F?3Se$
Warlord Morkh|F0dR6$
Warlord Sriss'tiz|F&C,,$
Warmaul Brute|F1cgR&2agt&1_gb&2wgg%10gx$0rgJ$0{h+$1<h%$19gQ$2fgU$1/hB$1TgP$1ug}$2Ggw$2sgQ$0vh8$1ug[$1Zh$$1@h4$2.gn$17h:$1rgh$1hgx$26gO$2Bgn$
Warmaul Chef Bufferlo|G1KgD$
Warmaul Reaver|F1ne#(1ddF'1_db'1^dT$2#dz$1jeO$1ie@$1ud<$1fdm$1ve.$1tdX$1seC$1vdG$23dh$
Warmaul Shaman|F2/dl%1ldp%1mda%1Xd`%2'd[$1ve+$1ne1$1qdC$2+d{$1fdS$
Warmaul Warlock|F1WgQ'2Th#&1KgI%13h4%2igk%27gg%10gj%2Tgs$1>gJ$1Xh#$1tgk$0oh>$0zgX$2{ga$14gX$1egT$1mgu$1(h<$2jgx$0ygp$2ig_$2%gE$1*gN$2/gY$
Warp Aberration|7;;Xz%;;V{%;SVz$;GUl$;8Ux$;YY8$;@XZ$;4W7$
Warp Chaser|(=TSD&=RSs%=7RU%<xQN%<gQY%=GS_%<7Rd%=(Qz%=9RD%=0Qb%<pQj%=1Sa%<jR+$<WT#$<tQZ$<KT#$==Rk$<xRN$<?R'$=ER_$<tSR$=ERP$=LQn$=&Re$<XRB$<iR?$=1QR$=KR4$=5Qp$<0RT$<AT+$=0Sp$=WSU$=2S<$=:R6$<ESr$<eR4$=;QY$<QQ[$=>Se$=DR=$<RSn$=4SJ$=CQf$=ISP$=;SS$=HRt$<cSa$=&Qj$<tR4$=MRK$=DS9$==Su$=GQw$
Warp Hunter|();_e&)b_c&)1_u%*S_;%)8^l%)t`2%+4_B%*%`>%*+_<%)>_(%)r_n%)A_9%)y_P%*<`>%*,_Z%)d`:%)'`#%)9_T$)J_q$)f_y$+wY:$+ZX{$+,_g$*D`0$)E_L$)1_#$*J_,$*X_%$)U_y$)f_Q$,'YG$+>_$$)a^f$)Y`.$*5_j$+4_q$+cY0$)l^m$*1_G$,,YR$)p`M$)@_v$*&_q$*9_`$)5_4$,:Z6$)M_[$)j`-$*6_&$*;_N$)q`&$*H_J$+J_=$+I_Q$*J`:$+A_A$,.Yp$)N`'$)5^[$+K_[$
Warp Monstrosity|7@*V}&A9Vi%@vVx%A{V1%@+Vl$?uVu$@FVx$AkUb$ArVI$@UVv$A=VO$@CW-$APVk$AiV>$@wVl$AsUo$A,Vn$
Warp Stalker|(,qX.%-#VA%-EXG%-VXH%.%W/%->[c%-ZWF%,sVR$,=V)$-lV0$-pV=$-yW;$,eWc$-Y[`$.'Wa$,-Wl$-gX<$-(WR$,w[l$-#[a$-eW1$-NX4$,p[C$-fW#$-2Ws$-wWa$-G[W$-W[p$-+[V$->^7$,PWG$-KWk$-)VS$-OVa$-NWy$.GWE$.QW;$-JVm$-3X?$,O[x$,UWY$,OV,$-2X&$,hVY$-[V<$,z[E$-YVT$
Warp-Gate Engineer|2<ZTN'
Warp-Raider Nesaad|F;1Wp$
Warped Peon|F+mW+),0Vh(+bV?'+vVb'+wVS%,$VC%+tVk$+ZVF$,/V[$
Watch Commander Leonus|F1nT2$
Watery Aspect|70j-8*0u-*%0u-7$
Watoosun's Polluted Essence|7.ofn$
Webbed Creature|U0(.J)/m.=(/X.K(/L.F'/x.W'/I.,'/a.4%/g.K%00.E$/K.9$03.N$0-.V$/x.9$/W.-$/^.$$
Whirligig Wafflefry|F.W[v$
Whisper|(Jn:`$
Whitetail Frenzy|(Ho<t$H^=*$H<=+$Gt<e$I%=+$H^<e$G@<P$HK<u$Ge<P$
Wild Elekk|(-qc}$-Rak$0Ugq$2.f=$,c`u$-*bs$/wa>$/ycv$,mdL$/Wc%$.=eV$12dC$.rgo$.Kdq$/ubl$/LaT$-hgI$/_ax$,)ft$.:b{$.(`>$/#a2$0nfp$1CdY$.Rbl$-bf9$/2`[$,<dq$.%e{$
Wild Sparrowhawk|(0Yhz$0:hp$01i7$0Xhl$0<i/$
Wildhammer Defender|F)URi0)*RF/(mR</)4S&-):RX-)CR@,):S6+)NRu)(aRF))0Rj))=Rv()$RN&)NRa&)=R6&).SB&)%S<&)$R>%)5RP%(vR6%)VRz%),Ry%)NRF%)-S0%
Wildhammer Guard|G(MS40(iRy)([Rh'(rRM',6RC&(XS)%*0RN%(}RZ%(uRd%(cRn$(MRk$
Wildhammer Scout|F(pS#)(@S9%(MR{%(OS9%(YRn$
Windroc|(/za6'03ag&0'bE%/+`g%0E`N%0,aQ%0Kb*%//b2%/qaT%0&a+$.TaD$/:b*$/5aq$.gb6$/Dau$01az$.Pb8$.Sbj$.GbP$.^aK$0@b.$0CaR$0,a3$0>`k$0Aaf$.RbW$/=bi$/bai$/uaE$06b($0@a{$.&`_$0Ib8$0.`}$/y`Z$/_a:$0Cap$0'an$/Qc%$.Qc0$.Gb_$/6bs$06`s$/4a:$.zbu$
Windy Cloud|U,r`}$/b`p$,#e-$.1a:$/Bc}$/gfO$1Dfd$1Lbt$.Ze6$/Ad-$11f&$15h#$2Kgt$/Ae$$05c6$-6c0$04`O$,1ab$/ebn$*Ya{$,d`v$-8dD$,UcM$,ka7$.5a.$,:bS$.Tgv$.<ab$/Va($.c`}$/dh$$,&f+$,fbd$1,h6$0hhY$/@g&$-Sg9$/Cak$0&b<$,ic3$1<c$$,HcW$/`ia$,Kg)$1)d&$/$g$$1>eH$/'cl$-?a:$0zf=$,6h6$,YdA$-eb$$.UhU$/Dba$1kcL$.ghM$,*aL$0Hk)$+pcO$
Windyreed Scavenger|F.D`@'.s`_&.[`l&.E`X%.a`e$.f`Z$.l`t$
Windyreed Wretch|F.Q`d'.d`n'.9`I%.p`v$.l`b$.u`j$
Withered Bog Lord|<62[q&55^=%5?[d%6C[z%5^^/$5i^($5&[i$5s[V$58[q$5^^D$6*^.$5Z^[$6J^0$5N^&$60^X$5C^I$5Y[r$5c[F$5H[M$5}[a$
Withered Corpse|F?-Re+>yRm(>`R`'>sRY&?ARk%?(Rr$?/RW$?7Ro$?&RP$
Withered Giant|<5'^$%5N^+%6J^/%5/^J%5V[R%5D[j%5^^T$6E[x$6+[i$5Q[E$6-^G$6C^9$6*[V$5t[F$5d[U$5?[Z$6;[j$5}[M$5&^B$5l[M$5X^I$62[u$64[a$5X[`$5A^1$5V^?$5s[h$5<[u$5G^R$
Withered Green Keeper|7KY;)'KC;H&KR;R&KT:5&KM:Q%KZ;8%KZ:g%K7:;%K9:O%K_:/$KN;[$KK:;$KD;V$KP;@$Kf:Z$K>:)$KI:s$KU:[$Kh;$$KI;#$Kh;E$K?:w$KU:G$Kb:K$KW;d$KI:E$K5:l$Kj;3$Kq:q$K>;`$
Withered Grimscale|AJF<$'IA;k'K(<%'IG<T'IQ<I&J);o&IS<$&Jo<&&Is<(%HW<H%IP<4%J7;w%Jb;z%Hk<I%K+;x$Hx<P$I%<E$J1<'$ID;T$Ic<2$I.<S$I.<I$
Witness of Doom|U?0_*$??^v$?E^Y$?U^G$?@^@$?M^j$?2^)$
Worg Master Kruush|F1'RI$
Worker|F(r+)%'r+_$(Z,.$(D+C$(,+I$(/+/$
Worker Mo'rrisroe|FO27h$
Wounded Sha'tar Vindicator|V)GY;&
Wounded Soldier|F3$OV$
Wounded Stormwind Infantry|F3%OQ+
Wrath Corruptor|F;ic8';ec'&;Yc=%;NcD%;wc-%<,c9%;Dbz%;_c$$
Wrath Enforcer|2U08X'Vd8f&V08`%Ug8^$Up8c$UD8^$Uy8_$Vf8J$Vo8H$U38i$UQ8`$
Wrath Fiend|2;wbc$<Fbv$<&bh$
Wrath Herald|26@Rp%6ASp%6TS6%6?R_%6HRy%6*S}$6QSx$6IS@$6HSc$6+SS$6JSM$
Wrath Hound|2<@c+$<KbU$<gbE$<Vbv$<%bU$<Kc$$<`bh$<7bi$<AbQ$<[bW$<8bU$<YbM$<8bG$
Wrath Lord|2AnWR'B6WY%B5Wi$B'Wm$ASW?$AwWd$A{Wv$AvW?$
Wrath Master|33:Q,$3TQ($3hR/$2pQy$
Wrath Priestess|2AMV/$A'V'$A<UU$AFU`$
Wrath Reaver|Q;{bw$<cbn$<6c,$<ib*$
Wrath Speaker|2<Rb8&8>cD$
Wrathbringer|2A,Uh&A^Us&ATU^&@sV#%AXV0%A8UO$A:Ug$@zUs$A<Ur$AaVQ$AIUu$AHVJ$AYVA$A:VD$ARVQ$A)V*$AZV[$A/V>$A+UW$AfV)$AIV9$
Wrathguard|24)R2(2IQk(2sR'(3bR8'2ZQ{'48Ql&4XQj&3.Q{&4JQd&2DQy%3lR)%2mQz$2RQr$2yR3$4>Q_$2[R3$
Wrathscale Marauder|F.n*C&.c)r%/6*(%/%*:%/6*B$/(*I$.t)o$.l)k$/E*A$/H*7$/C*S$/K*%$.{)x$.M)q$
Wrathscale Myrmidon|F&#*}'&)*W&&_+y&%u+[%%v*R%&4*5%&$+j%&B+v%%e*g%%k+$$&Q+z$&H+e$%d+=$&8+4$%u+;$&(,$$&/+=$%j+4$%b+[$&5+%$&B,3$
Wrathscale Naga|F&#*s&&'*E&%d+,&&H+q&%w*7%%j+y%&'+[%%b+K%%w*`%%f*^%%c*v%%k*J%&#+D%%s+o%&/*1$&Y+s$&.+}$&>,($&4+l$&1+;$%t+O$&M+}$&+*c$
Wrathscale Screamer|F.%)O&-[)f%.B)f%.C)V%.$)s%-T)N%-l)l$-N)>$-P)4$.*);$-p)F$-i*-$-`)9$
Wrathscale Shorestalker|F-g)e&-_)=%.-)b%-o):%.2)F$.5)T$.$)/$-K)g$-O)E$.&)C$-K)T$-X)l$-J)s$.4)q$-L*($-f)O$
Wrathscale Siren|F%h+k&&Q+o&%k*l&%u+,%%h+T%%r*?%&?+p%&S,#$&-+M$&8+R$%}+x$%y*H$%f+E$&/*3$%p*[$&:,/$%r+5$&:+<$%z+Z$&3+3$&2*j$%v*t$%z+h$&1*K$%f*z$&&+%$
Wrathscale Sorceress|F/0*7%/7*R%.}*A%/[*1$/C*2$.l*P$.k)y$/M*G$.u*%$/6*F$/,)s$/7)z$.c)l$.s*H$/R*4$
Wrathwalker|2*YUI)*vTr&*JTq&+;U0&*xUE&+LTx&*aTw&*RUT%*_U8%*hT^%+5Tw%++U2%+MTk$*fUT$*uU&$*MU#$+5T_$+#UP$*tTV$*mTy$++Tx$+%T`$+EU9$+*Ti$
Wrekt Seer|F-tXq&-qXZ%.:XY%.+Xw$.<Xq$.KXb$
Wrekt Slave|F5Pe_)69`z(5`ea&5K`j&5Eem&5Ze}&5{f)&5h`8%5X`5%5f`m%59e_%5:f#%5Hex%5ceq%5tek%54eq%5a`Y%5z`y%6'eW%5l`W%5ta'%6/em%6&a4%5T`R%4veo%5N`d$5X`d$6.a($5p`e$5re{$5E`Z$
Wrekt Warrior|F-mXb%-bX_$.PXf$.+Xq$.9X_$.@Xp$
Wretched Captive|FO)9@$
Wretched Devourer|FXX:6%XI9}%Xf9f%Wd9{%Wx:H%X}9P$XS:%$XJ:3$WW:7$Xs9n$W}:0$X[9u$WX:E$X<::$Xi:=$X3:H$Xm:1$Xe9Q$
Wretched Fiend|FX+:0'X^9Y&W_:=%Y09C$Xk9[$Wa9z$Wp:`$Xe:'$Y.9i$Xp:$$Y+9S$XQ9r$Wb:V$Y&9;$X@:($Wf:*$XM9K$Xk9?$Wm9{$X#:Q$WE:>$Xd9G$Xq9M$Y:9G$Xv9C$
Wretched Hooligan|FM#;I)M';2'Lu;e&Lo;D%Lm;W$Lv;x$M%<#$
Wretched Thug|FLs;J*M(;I%Lg;H$Lx;U$Ln;`$Lv;p$Ly;=$M'<#$
Wretched Urchin|FOy9e0OP:0(OE9S'O6:)'Og9`&OU9_&O%:0&OD:7%O<9G%Oz9K%P/9O%Oy9Z$P.9a$OY:=$Ol9n$OI9L$Ox9=$Oo9F$OM9v$Of:7$OB9j$On:-$O[:$$P09p$Oy:5$OB:)$Og9M$O_9V$N}:E$O5:;$O^9F$P79y$P(9z$O(9j$Om:B$
Wyrm from Beyond|(8[[z&8a[f&8`^`%8F^V%8r^i%8S^<%8y[L%9(^g$9*^t$8J^I$9Z^W$8j[K$8e^1$8p[V$
Wyrmcult Blackwhelp|-<vbw'=#bl%<fbv$<qc+$=*b^$
Wyrmcult Blessed|-<tb`%
Wyrmcult Hewer|F<p^m'=7`t'=(`R&;n^3&=1^K&;z^0%=a^+%<g^_%<}^^%<-^;%=a^D%=u^2%<q[t%<B^p$=k^8$=4`d$<a_#$=[[s$<>^}$<U_($<0^0$
Wyrmcult Hunter|F=$`Q$=4`p$=0`Y$
Wyrmcult Poacher|F=%^K*<7^>(<[^c'<3^+&<a^u&<q^#&<l^V%<E^f%;l^4%=7`v%=U[s%<z`M$=8^E$=^^@$<P_$$=b^-$<u[q$<q^h$=-`T$=3`j$=b^7$;y^8$<)^4$<4^R$=r^5$<x^[$=J^2$
Xerintha Ravenoak|F<H^:$
Xirkos, Overseer of Fear|3.mhw$
Yaluu|F4NXq$
Yasmine Teli'Larien|FQH:V$
Yellowgill Frenzy|(K,<t$Ju=+$K<=+$Ii=K$Ij=+$Iz=<$I6<t$Jd=;$J1=*$JA<t$JR=*$K,=<$Jd<t$IW=;$IW<t$JB=;$
Young Crust Burster|U<I`:'<-`Q&;z`H$<a`%$;^`x$;ha$$;xa#$<8`@$<S`%$<(`c$;z`i$<'`?$
Young Furbolg Shaman|F-,*+$
Young Sporebat|(5w^k%3y_d%3}`($5z`1$6#[<$12^H$1`^j$1A_.$6<_L$3$a4$4`^%$3Z^f$5b_n$1n`%$2W_y$5l_E$1:^R$4x^x$2k_w$5Q_^$5G_F$1<_s$1:^r$24^?$2J[s$2w`.$65^o$24^2$2y_R$6D[`$3u^}$1n^A$3(_m$2V`>$5b_,$6#_F$5{_S$6L^Q$2ba#$3:_p$2W`u$3'^,$4p^Z$3R_i$4f[F$3X_a$4F[r$1>[=$57[=$5J_w$5q_M$6S[N$5b^g$3n^2$5@_`$50[S$1A_8$23_y$1A__$5?^g$
Yrma|GXm8x$
Yurial Soulwater|F-J^S$
Z'kral|228T9$
Zabra'jin Guard|G4hdo*5'e('4peC&4qe'&4VeD%5;e(%4^d}%4Te8$
Zahlia|F/M[m$
Zakk|(:*Z6$
Zalle|FO88c$
Zandras|2)FOb$
Zarakh|(/T.K$
Zaralda|FO+7_$
Zaxxis Raider|F;MWK*;^WW';^WH&;/X.%;>Wm%;4WM$;WWd$;.X:$;IWr$;,We$;ZW<$;2W[$
Zaxxis Stalker|F;*X3%;<WR%;1WZ$;2Wp$;ZWT$;:Wd$
Zelan|FOv7r$
Zevrax|20),9$
Ziz|F())=$
Zombified Grimscale|AJ9;y)Jx<&(IT<7(J$;z'IH<#&K0<&%Ie<+%J[;}%I&<E%JA;o$Jh<)$I.<Y$I5<R$ID;n$IV<R$I%<S$Ho<R$
Zorbo the Advisor|F2:dd$
]==]

BN.CREATURES[571] = [==[
"Buckets" Cleary|J46,X$
"Lunchbox"|(0;IS$
"Mad" Jonah Sterling|G'2.l$
"Patches"|A:*A_$
"Red" Jack Findle|F7E:?$
"Scoodles"|(&8.9$
"Tiny" Jimb|F(x0_$
55-D Collect-a-tron|P2?GV$1DFl$1uF{$2WGG$1{Ft$
7th Legion Battle Mage|F2)6_)2<6A'
7th Legion Cavalier|G296J$2K6G$1Q6Q$2J6b$1l6N$
7th Legion Chain Gun|U1b55'
7th Legion Cleric|F408Y&1d5y%
7th Legion Elite|G1d5y'
7th Legion Harpoon Gun|U418a'
7th Legion Infantryman|G1u6=,2G6V(236V(1l6V'1_6U&2&6D$2?6W$1n63$2;6I$1>6E$
7th Legion Rifleman|F1b53&1c59$
7th Legion Sentinel|F2)6^'1e6J'2$6:&1s6E%1>6E$1p66$
7th Legion Wyrm Hunter|F4.8X.
Abandoned Fuel Tank|U-pJn$.?K-$..K,$.WK$$.cJv$.&K5$.7Jm$.&Je$.HK5$-wK-$
Abandoned Pack Mule|(+q/-(+t.t&+z/>&+_.h%+^.z%+X.Y%+R/X$+W/D$+d.P$,>//$+i/V$+[.>$+U/4$+O.g$+R.r$+^/b$+z.6$
Adarrah|F56*z$
Admiral Barean Westwind|I.m7V$
Aerith Primrose|F7_:7$
Agmar's Siegesmith|F2-=&(
Aimee|F8&:D$
Ainderu Summerleaf|F7y:d$
Ajark|G65E?$
Akali|V:_+f$
Akali Subduer|F:U+f):c+o&:c+Z&:q+h%:g+w$
Akiaruk|F)C0:$
Alanna|F6Y1($
Alchemist Burroughs|F7s;'$
Aldur'thar Sentry|A<Y>K(<j>J$<Y>@$<U>Y$
Alliance Conscript|G1X:g/2%:V'1i:V%24:M%1a:_$
Alliance Corpse|F,;'j',9'U&,Z'f&,*'d$
Alliance Deserter|F/:In/
Alliance Infra-green Bomber, Parked|P<v>M$
Alliance Infra-green Engineer|F<w>L$
Altar Warden|87O,V%7-,:%7s,#%7p,9$7r,E$7=,#$7?,d$7d,K$7C,t$7o,j$7Y,A$7c+p$71,}$7/,+$7D,?$7c-0$7>-/$7p-$$71,k$7*+y$7k,X$
Alystros the Verdant Keeper|).e8Y$
Amberpine Footman|F0z0g'0y0Q&110a%1&0c$0m0W$
Amberpine Scout|F0d15-0^1A'0q10&0/1<&0}0{%
Amberpine Woodsman|F0p0Z%150R%0t0K%1/0c%1+0A%
Amera Sky|F7i:S$
Amphitheater Spectator|F7j0?,7R/w*7t0,*7K0/*
Anatoly|F2l,p$
Ancient Drakkari Soothsayer|A4n*m'4}*v$4s+#$
Ancient Drakkari Warmonger|A4y*o&4s*h$4t*x$4l*t$4c*k$
Ancient Sentinel|P<o2S$=.2I$
Ancient Watcher|87d9j$75:.$
Angelique Butler|F7t:c$
Angelo Pescatore|F7T:O$
Angrathar Aberration|B4d<L,4v<>)4o<n(4[<b&4s<S$56<[$
Angrathar Geist|A4X<a$4w<=$
Angrathar Necrolord|G5/<z$5'<X$56<p$4s<i$
Animated Laborer|A>O=o'>V=g$>R={$
Anmarie|(?^:Q$
Anok'ra the Manipulator|A2I>v$
Ansari|F7`.Q$
Anthar Forgemender|I?S:U$
Anthis|G0S2B$
Anton|F'`+Z$
Anub'ar Ambusher|A1d?Q)1Q@C(1_@8(1j?v'1Y@#&1E@G&1i?b%1m@-%1e@E%2@@B%1R@6$1Z?V$2>@X$2C@N$23@P$
Anub'ar Blightbeast|A31>r12}>S)2}>e(2o?.'3#?2&2->`&3.?%%2m>V%2y?$%2w?>$
Anub'ar Cultist|F2}?0+3+>o+2m?:)2}>X(2J>e&3)?%%2a?&%2G?*%2u>R$2n>c$2N>u$27>c$2l>n$2g>X$
Anub'ar Dreadweaver|A21@<%1S@;%1`@B$1b?N$
Anub'ar Slayer|A2m?+,2W?(+2`?=+2i>T)3.>`)3&>k(32>z'2a>q'3(>M&3$?7&2S>X&2O?8%37>m%2u>J%3-?0%2M>b%2d?0$2S>x$2a>O$2k>H$2m>n$2*?;$23>9$2?>V$2p?F$2:>k$28?O$2-?Q$2{?B$21=}$
Anub'ar Underlord|A1o>a-1m>L(2(>A(1k>k%1h>@%1v>k$1y>N$
Anuur|F?T;A$
Aotona|*7[Fk$6<Fk$6PE2$70GA$7gET$7`G#$
Apothecary Celestine|F,r'.$
Apothecary Dorne|F(C+S$
Apothecary Maple|F=Q6?$
Apothecary Scyllis|F+Z(B$
Apprentice Osterkilgr|A=bAy$
Apprentice Ranch|F1WI;$
Apprentice Trotter|F1_I?$
Aquanos|77e:T$
Aqueous Spirit|78HI>%90I3%85IC$8^I9$8PII$9$I-$9FHH$9THJ$9#IF$8mI/$91IR$8-IZ$9KHQ$9$I#$89IL$95HU$9>Hx$8_IG$
Arcane Serpent|-2TLD(2KLY'2GL6%27Lb$2pKn$2MM-$1lL8$
Arcane Wyrm|-/[=H(0C>)'01=i'/R>+'/o=n'/d>'&0L=d&/U=@%/C=S%0?=@%0i=8%/<=b%03=H%/L>%$0A=}$0%=l$0V=E$/Z=p$/5<T$/-<q$0U>%$/J=3$/?=?$0#=x$/:=+$0.>$$/L=S$/p=6$0X=($/D=($0a=d$/q=Q$/q>.$0E=o$/$<b$/;<l$/3=S$/w=I$0O=L$/h=V$0L=9$/q=[$0*>.$07>+$0b=q$/1<b$
Arcanimus|70h?c$
Arcanist Adurin|F7[:c$
Arcanist Asarina|F?N:^$
Arcanist Firael|F7[:`$
Arcanist Ginsberg|F7s;'$
Arcanist Ivrenne|F7[:c$
Arcanist Miluria|F7^:b$
Arcanist Uovril|F7[:a$
Archbishop Landgren|G<IFC$
Archery Target|P,}'O&
Archmage Alvareaux|F7g:}$
Archmage John Nicholas|F7t:}$
Archmage Modera|G7e:o$
Arctic Cloud|U/-<W$=a/0$=x='$<:=e$>_6Z$2<;z$>[Au$4:=7$1k=d$9.6y$/}7{$4$7t$>q;?$:x2^$1K:O$1Q8=$464y$59:}$<A6%$;V25$9.4n$:A9-$=48d$;k/x$1J5P$5m;U$8C?C$2b9X$<Z/k$8d=*$>&0>$>I8J$9f5[$<l7h$:c6B$3O6:$=(A%$9f<j$8+6l$2y8`$;.2P$;@@d$<Z8l$0N;z$0Q5.$=*:p$/A>4$;v:[$4x7d$9H7}$1+=d$
Arctic Grizzly|(2>=T&3;;l%1f<Y%1'<P%3H<)%4#;Y$4864$17<S$0+6Z$0^7T$10=R$1V<A$1W='$0e78$1}<X$3T4{$1+>%$1(=k$3T6T$3t6P$3v68$18=-$1:<{$3i;i$/76c$0o7B$/s7Y$1f=F$2p<<$1g=_$3^4S$/I7$$/g7%$1&<n$1T=M$/v6j$1d=.$0279$1><g$4&6($/J6a$1[=U$
Arctic Grizzly Cub|(4.6(&19=*%3J<*%1b<R%39;m%2==V%1*=a%1`=/%1+>%$1g=G$2o<=$/u7Y$/I6_$1:<d$1{<Y$1V<A$/N6p$3T6S$0y<[$047R$0n7B$0`7@$3h;h$1'<n$/h7$$1[=U$3Z4{$3a4U$1Z<}$1f=9$0_7T$1g=^$/-6`$16<Y$/v6j$4%6Q$0(6W$4%;_$
Arctic Ram|(2V6e'1k7&&49<.&1F6'&0w5Z%0Y6c%2J>%%5<;a%3*6v%0[65$4v;C$4;6Q$2(7*$4y7P$0h6S$176K$5Q:f$5/7q$1+5Z$0i5p$3%=A$0d6)$38<t$5M;d$4x7C$5@:N$2E6y$3,<q$4l77$31<d$5O:V$2e6q$
Arcturis|*1D0m$
Argah|F/8J($
Argent Champion|G958g)949&(8n8z'9#9,&9)8n$
Argent Commander|F7E?/(7H>t&78>>&7I>g&7M?'$
Argent Crusade Rifleman|F1#5('
Argent Crusader|F6j1M)7p>j(6T1b'6V1Q%6t1k%4@5T%4<5b%7x>a$6e1@$6Z1s$8(>L$6g1Y$6r1_$
Argent Custodian|F?K:d$?B:o$
Argent Footman|F61.[(7(0-'5R0%%5V/r%64.S$61.n$6<.m$5c/z$
Argent Horseman|F495U$
Argent Mason|F9G9r'
Argent Peacekeeper|G?C;D,?R;>*?T;))?+:s)?D;5(?D;)'?Q;L&?.;,&>{:x%?e::%?C;W%?H:B%?J;v%?W;_%7d:/%?;;K$?8:u$?l:x$?4:b$?b:f$?n:l$?c;J$?.;?$
Argent Skytalon|-9J9g%9O9}%
Argent Stand Defender|G6v10*6`1;'6V1$&6n1#%6Y1/%6j17$
Argent Tournament Post|V?);/'?&:k'
Argent Warhorse|(8J13&7}1/$
Armored Blue Wind Rider|(7n:5$
Armored Brown Bear|(7o:6'
Armored Snowy Gryphon|(7n:5$
Artruis the Heartless|B75CB$
Ascended Mage Hunter|F0EIt'
Ashwood Trapper|F1j,R&
Aspatha the Broodmother|(.gH}$
Aspen Grove Supplier|F1L0;$
Aspen Grove Trader|F1L06$
Aspen Grove Trapper|F1K0>&1E04$
Aspirant Forudir|F?N:X$
Aspirant Naradiel|F?H:X$
Asric|F?f;9$
Assistant Apothecary|F(R+S)(<+k'(@+W&(Y+D%(Y+T$
Athan|P=62I$
Azjol-anak Battleguard|V1c>f&
Azure Dragon|.128l%1s94%119*$1r9o$0<:C$1@8{$1L8j$128V$/s:U$/Y9f$0}9?$/e:D$
Azure Drake|.0{94&0-:5&0}9C&1g9W$1u9:$0P:9$03:)$/z:I$/n9J$/_:C$0B9}$0+9V$1X9O$/s:>$0F:8$
Azure Manabeast|25}:k$
Azure Manashaper|F6I:5'6[:E'6g:u'7$;7&
Azure Scalebane|-6J:<$6+:;$6[:C$6j:Z$7+;'$7#;:$7A;P$7O;J$6c:m$7A;F$
Azure Spellweaver|-5}:k$
Babagahnoosh the Grumpy|F7X::$
Backbiter|(7h:9$
Baelnor Lightbearer|I?S:T$
Baelok|B9^=Q$
Bailey|F8G6K$
Bakor the Gangly|F7p:W$
Balar Rumsbane|F./)t$
Banshee Soulclaimer|A723_&7<2?%6t3Q%6x3o%7.2{%6w3_%6{3,$7:3Q$7J2R$7^2:$763A$8)3[$7;21$7F3j$7%2_$7Y3_$7p3K$7X3=$6y2U$8&3r$722M$7F3C$7a2J$762i$7e3C$7t3i$
Barnabas Frye|F,Z&z$
Baroness Zildjia|F7w:z$
Battered Drakkari Berserker|F4s5;$5%5&$4,4a$
Beau|(+E/4$
Beem Goldsprocket|F-<GN$
Bellinger|F8G6K$
Beryl Hound|21fHS'1nHm&1cHD&1<HD%1HHg%1ZHR$1CH/$16HR$1SH<$1qHC$1{Hb$1fH6$1yH=$
Beryl Mage Hunter|-0SJ((0rJ<'1.Iw&0sJ,%0MJ5$18It$0oI}$0hJ7$1(J)$0gJ+$
Beryl Reclaimer|F1GHD)1FH-(15H[(1jHk'1uHQ'1>H=&1qH@&1CHS&1WHY&1_H<&1lH[%18HJ%1QHi$
Beryl Sorcerer|F1'J3&0eIu&1#Iz%0iJ5%0`J%$12Ip$
Beryl Treasure Hunter|F1<HT(1MH<(1HH/'1dHU'1[H?&1;H9%1oHL%1GHg%1vH>%1AHG$1PHH$1dHB$1cHm$1ZHb$1THp$1rH[$1BH$$
Big Electromental Flavor|73;F7&3>G8$33GH$
Big Roy|('4/5$
Billie|2,r&l$
Bimble Sparkfingers|F7s:R$
Binder Murdis|F->(<$
Birmingheim|G4?5S$
Bishop Street|F.y7q$
Bitter Initiate|F<V>G)<_>Q&<^>=&<Y>1$<M>O$<O>7$
Bittertide Hydra|(8BFw%8>FZ%8GG1$8_G=$8cGz$8QG&$8>Fj$8jGj$8iGA$8QG4$8dGN$
Bjomolf|(-o0#$-b/r$
Bjorn Halgurdsson|G+V)a$
Black Conrad's Ghost|A)2/)$
Black Knight's Gryphon|A?M:5$
Blackmaw|7?:7Z$
Blacksmith Goodman|F/Y7^$
Blakelow|F/5J'$
Blazik Fireclaw|F7Z:7$
Blight Geist|A8X2e*8`3#)812L'8d2X&8^2o%8O3#$8p2S$8s2}$8q2i$9%2_$8k2q$
Blightblood Troll|B8`2i$8t2e$8w2x$8d2}$
Blighted Corpse|A7QCO'7YC[%7hCW%7YC<%7bCv%7UBc%7nBm%7cC/%8uDM$7rC#$7XD#$6eCC$7bBq$8[D$$9'DF$6mCe$75Bg$7yCH$6RDB$8<DM$7rC2$6UC#$7(BY$7QC+$6lC($7+C=$6PD6$8BDU$8RDV$6oCR$80C:$7,Dc$7HBo$7PD:$7gC:$6wE'$7JCq$8mD-$84CX$7yD#$7TBt$6hBi$7{Cl$6RD'$
Blighted Elk|(1V@:(23=q%1T>W%1_?U%2&>:%1h@F%1w>W%1f?-%0v4i$4852$1l4C$4Z5N$1)4v$405*$0k4N$1p>G$1b>N$1_>p$1f>=$1f?h$2%=z$0c4a$1}4A$1$4E$0e4=$1p@-$0{4X$455B$1t>'$1f>/$
Blighted Proto-Drake|(<A9?$<L91$<H9K$<K8z$
Blightguard|A5c44%8F2W%8r3&$8Z2Y$8y2C$9#2t$9*2h$693m$8D2i$8W2L$8O31$5u3[$893$$8n2Y$8l2?$6,3Y$8U2p$8B33$5U3s$5c3b$
Bloated Abomination|A9=29(8v26%8`27%8x2Q%862>$8e2C$7}29$9#2B$952B$8R24$9-28$7{2M$
Blockade Cannon|P*>1}'*f0y'+m2-'+H1+',,1D'
Blockade Pirate|F*?1}.+G1+.+o2,.*e0x-,+1C-
Blood Guard Tor'zin|G1i@k$
Blood Shade|A&v*8''3*i&&y*'%'O*Y%&o)u%&}*G%&m*1$'.*L$'9*I$'%)m$'P*d$'#*U$
Blood of Mam'toth|U8F,6(8:,?&8W,<&85,i%8H,L%8F+x%8T,(%8P,W%8*,)%87,L$8D,c$8F-$$8S+o$8:+j$85+w$85,w$8^+y$8:-*$8A-7$8)-$$8_,+$8i,Q$8@,s$8(,i$84,-$8B,)$8++r$8+,`$
Bloodfeast|G/V8@$
Bloodmage Alkor|F.eH{$
Bloodmist|(1x=$$
Bloodmoon Cultist|F4B(H-4S(j'4/(Z%4T(z%4,(o%4E)&%
Bloodmoon Worgen|F4D(P%4A)#%4R(u%4E(C$4L(d$45(i$4W(e$4=(p$4^(T$4/(q$41(_$46(M$
Bloodpaw Marauder|F0(4m%084r%/-4i$/q4j$/B4V$/Q4Y$//4W$/d4c$
Bloodpaw Shaman|F/S4W&/q4Q&0+4g&/E4F&024T&0?4g%/h4W$/s4[$/74J$/=4U$//4X$
Bloodpaw Warrior|F0#4Q(004X&/V4P&/v4c%024C%0)4j$/?4R$/G4D$/84J$/d4[$/k4G$
Bloodspore Firestarter|F.2Ie&.6I-&.,Is&.OI;%._HY%.CH9%.+IQ%-qIf%-cI[%.CIH%/JH3$.UIL$/KHd$-qIP$.2H^$/^H+$.rHR$.8IE$.8HR$.?Ir$.tH+$/RHQ$.,I?$.?HI$.SI#$.`I)$.jHJ$/EHN$-nI<$.5HG$-yIs$.#I_$/9HZ$/#H0$
Bloodspore Harvester|F.fIO'.EI$&-iIf&.LIE&-fIN%.^HD%.KHU%/;HF%.qH/%.:H_%/&H+%.lIF$.:I&$-bIq$..Ij$.sHC$/'HG$/1HU$/`HB$.-I3$/@H5$.'IX$..H<$-uIV$.6IX$.$Iy$/[H[$-pIE$.AIV$.RI.$.>I=$.8Ir$./HS$/iHE$.7IM$.PH7$/lHS$/JHX$
Bloodspore Moth|(.qI$).rI4&.dHv%.PHI%.lHN%.>Io%.?IW%/;H;%-yI_%/JH>%/QHZ%.BIJ%.CHS%.qI=$/LHO$/NH*$-jIL$-wIN$.QIH$.1Il$.WIS$-nIV$.zHC$/(HY$/)H4$/mHK$.#H>$.5HQ$-jIg$/2HN$.AHD$/:HT$/AHM$.6I^$/iH[$/cH,$/[HF$
Bloodspore Roaster|F-}I9'/'HQ'.;I6&.HHK%-gI@$-yHC$._I/$.=Ic$/`H8$-xIF$/1HB$.DH^$.JI0$.BI($-{Ig$/dHK$.KI#$.(I/$
Bloodsunder|B9^=N$
Bloodthirsty Worg|(*)+$$){*s$
Blue Dragon Egg|U=0;4*=J;L)=V;v)=[;b)=M;k(=m;}'=.;_'=U;U&=?;W&=<;x&=A;g&=a<-&<g:r&<Z:U&=e;q%=4:u%=8;I%<o;F%=):f%<u:Z%=/;E%=d;B%=O;E$=;;l$<l:z$<W:m$=L<&$=B;?$=N;:$=*;o$
Blue Drakonid Supplicant|-1sL{'2)Lx%
Boiling Spirit|73fIE(3SI;(3KI5$3sIN$3KIH$
Bone Giant|B<j<v%<^<X$=)<z$=&<Z$<A<J$
Bone Gryphon|A<CDV$
Bone Guard|B:8?N$:-?n$
Bone Sentinel|B=G@7$<x>J$;/<&$=?>J$<u@*$>V?C$=X>J$
Bone Warrior|A3gEY%3:F*%3&EP%2rEQ%38Er%30Ej%3SEk$3mEt$3vEm$3HE?$3GF-$3BEZ$2rEb$2tEt$3YF+$3YE9$3YEu$3oF*$2xEk$3&Et$
Bonescythe Ravager|A8$D4-7jD)+8-DE(7XBr(7sB{(8:D9'7bCR&8-DQ%7oCh%6kBv%7'B{%7_Bb$8FD3$7[CJ$8ID>$7NDh$76Dh$7/Bj$6_D.$7HBg$6[D_$7xC;$8IDL$6fDp$8ZD>$87CP$8(C@$80Cc$6MD>$7&C;$6eDB$8SDG$7'De$6[Cv$8ZD*$7=Ba$7yBj$7sC3$7HC2$6xDU$6nB_$7*CH$7rCI$6[DH$7'C0$7YCk$6hCl$8ADD$7zCX$77DW$6gC^$80CG$7(Bc$6sDd$73C+$7kBg$
Bonesunder|G0t:d$
Bor'gorok Battleguard|F4#Ho(41Hl%3vHp$44Hc$4+Hy$4(Hc$
Bor'gorok Peon|F4%Hn+
Bor'gorok Wolf|(4'Hj%
Bozzle Blastbolt|F?::e$
Brammold Deepmine|F7_:E$
Brave Storming Sky|G0yD9$
Breanni|F7s:4$
Brend|F233&$
Brita|F=XB<$
Brittle Skeleton|E23C:82*C4)2:C2&
Broken-down Shredder|P2c0M%2q0>$3)02$
Brokkan Bear-Arms|F/6J2$
Bromm|F-wGV$
Bronze Shrine Warden|.3(7H$
Broodmother Slivina|.:5FK$
Brote|F0L6R$
Broxel Goldgrasp|F??;&$
Brune Grayblade|F.2*0$
Brunnhildar Challenger|F;=3I/;)3^+:h4+'
Brunnhildar Prisoner|F<<0j&<)0I$;r0N$<@0G$<;0V$<@0x$;n0d$<'0i$
Brunnhildar Riding Bear|(:b3n(
Brunnhildar Warbear|(;A2}(;s2/%;N2G%;Y2.$;b2>$;k29$<'1}$
Bull Lion Seal|('{&w&'C'C%'L'7$'Q'A$'z'8$(,')$'Y'8$'X'%$'k'@$'l')$
Burning Depths Necrolyte|F3g<N(3Q<o&4(=8&3s=:%3f<X$3e=%$3k<g$3c<r$3h==$
Burning Depths Necromancer|F4&=U'3t=_%4:=K$4.=k$4&=z$4:=U$
Burr|F7I4_$
Bythius the Flesh-Shaper|D8_CA$
Caged Geist|A8a3'%
Caiphus the Stern|I?A:U$
Camp Oneqwah Brave|G25+i'2<+Y%
Camp Winterhoof Brave|G.y,6'.b,3%.m,6$.o,A$
Camp Winterhoof Wayfarer|F21,>(
Camp Winterhoof Wind Rider|F.m,+%
Captain Aerthas Firehawk|FB-;t$
Captain Bonemaw|G0S2@$
Captain Brightwater|G.m2t$
Captain Drayzen|G1U<($
Captain Elleane Wavecrest|FBL;2$
Captain Emmy Malin|F05>c$
Captain Hartford|F=)Fl$
Captain Iskandar|G1Y:h$
Captain Jacobs|A/BGJ$
Captain Olster|F+0&Z$
Captain Shely|F.27J$
Captain Welsington|F=(G'$
Captain Zorna|G.y3J$
Captive Aspirant|F?R=3'?P=$%?Y<u%?S<n%?Y=?$?L<t$?E<Z$?S<Q$?d=0$?V=K$
Captive Proto-Drake|-;m1&%<90a$<00C$<-0T$;w0m$;V1$$
Captive Stone Giant|=-;(;$
Captive Vrykul|F:j5'(;(5.':e4n';64l':v4_%:i4f$;/4u$
Captured Champion|F8,1w$
Captured Death's Rise Spy|F<PF6%<MF($<EF@$
Captured Drakkari Scout|F6'4o$
Captured Rageclaw|F5*1q)592*'5F1w'5)2)$4w1u$591q$
Captured Valgarde Mage|F*/*y$)u*P$
Captured Valgarde Paladin|F*&*@$*5*i$*:*6$***R$)t*v$*$*b$
Captured Valgarde Priest|F*8*G$
Captured Valgarde Warrior|F*8*a$
Carrion Condor|(12B[01$C=-18CE,1+B$+19Bv&0SCU&1;Bf%1AB_%1bBr%1ZBd%1GC/%1WBT%0lBa%1UB%%1'At$19C<$0rC;$10BL$1%B,$1IB($0kBQ$0mCW$0XB^$1XB:$
Carrion Eater|A6r1_$6S1H$6v1I$6u1n$
Carrion Hunter|A:p=H.:X=X,;:=X+;^>W)<&>F);Y=V';Y>%&
Cavedweller Worg|(={4&'=k3}&=f4-%=y42%>'4?%=f4:%>)4*$=94'$=.4*$=V4;$=13q$
Cerberon|B8YC8$
Chad Carter|F5p2B$
Chained Abomination|A9jBP&9VBE%9ZB7$
Champion Faesrol|F?H:[$
Champion Isimode|F?N:^$
Champion of Sseratus|F911M%8y1e$9&0j$9U0o$9G0q$8g1k$8w0o$8i1t$8u1'$8r11$9a1#$
Charge Target|U?l;*&?X;O%?(;($?_;k$?`;Y$
Chieftain Burblegobble|F0kEj$
Chieftain Gurgleboggle|F1}D($
Chill Nymph|F-'+b(-.+q',r+n',x+V&,x+{&,l+Z%,u+N$-++R$
Chilled Earth Elemental|752@7%4`?[$4O>q$4pA*$4j@I$4}@P$5A?v$4aA3$5*@#$5b?x$5W?5$4;?[$4<@/$4h@7$5E@G$4*?v$6&?G$57?s$40?k$5IAC$5_?E$4i?g$58AN$3l?x$5iAl$4vA?$5n?m$4x@'$5`?n$5eA[$5l?^$5sA@$4x?s$4x@F$4A>n$3bA:$5k?8$5X>z$5HAS$5d?T$3XA1$4e@$$5@@.$5fAE$5rA[$62?J$6-?9$3i?k$4_AO$4y?h$5u>y$5j?L$4E?$$
Chillmaw|B>)@7$
Chillmere Coastrunner|F,R0e$-U1/$.B1($-L1O$-p0}$-v1D$-b1>$
Chillmere Oracle|F-E1<%-b1L%-U1&$-x0h$-R1J$-30u$
Chillmere Tidehunter|F-T1G%,M0n%-d1P%-l1H%-00v$.'0o$-E1?$
Chilltusk|F3}7A$
Chosen Zealot|B8Y@=;8p@F7
Chulo the Mad|F6u.r$
Churn|73gIH$
Cielstrasza|-1L9A$
Cinder Cloud|U9OFf$9iFF$3X=t$9bF[$3Y<T$3P<o$38=Z$3f<n$3==x$3b=_$3j<W$3U=N$
Citadel Watcher|A9.?p%8o?e%8o>e%8*?#$8S?'$8f>X$8C>x$8<?+$8x?T$8S>P$8N>a$8M?3$94?`$8a>g$8%>E$8Z?6$
Civilian Recruit|F-hGM,-;G_'
Clam Master K|F-yFf$
Clandestine Cultist|F-[GS'
Claudia Bloodraven|F6S11$
Claw of Har'koa|F7$-a%63.#%6t.)%6&.-$7.-k$5{-t$5l-p$6P-Y$6'-Q$6R-u$6i.8$6K.#$6Z.F$6E.8$5_-g$5m-?$5r.#$5e-/$7'-z$6K.?$6$->$6P.R$6m-E$
Claximus|F22Jk$
Cleric of the Crusade|G(z*D$
Clockwork Assistant|P7i:P$
Coldarra Mage Slayer|22@Kj%2=KI%1zK[$1pKB$2,Ki$2)K2$1xKN$2<K8$2'KA$
Coldarra Scalesworn|-2vL?&3+LT%3)L?$2nL^$30LH$2{Lc$2iLJ$
Coldarra Spellbinder|F27K@(2/KW'25Kh%2;K3$1{KZ$1pKB$2CKj$1yKM$2)KD$
Coldarra Spellweaver|-24KQ$2*K^$2qL}$2DKh$2_K;$2%MK$2oL^$1pLr$2VKi$24K^$1bMM$3)Ll$2=M$$1JLe$1hK>$2`KT$2iL8$10LY$1YL)$1XM3$1/M#$2$Kx$26M;$2*KQ$2DMK$1AM5$2VKy$2zL($2$K7$1lKk$
Coldarra Wyrmkin|-1IM<$1uL2$1iM;$2UKF$2=M6$2rL&$13Lj$2MKq$24K3$2yL9$1ZLR$25Lv$2bL1$24Kh$2&KG$2-M4$2aLx$2+Lj$1SM%$1<LT$1CL[$2^Ko$1EM$$1OLu$2gM)$2{Lf$1lL($1vM?$1OMD$19Lb$2EKy$2qL1$23MN$19Lt$1gKz$2aL;$1JL&$2)MW$
Coldwind Waste Huntress|F5=:y%5o;h%51;A$5,:_$5#:r$5&:N$5.:p$
Coldwind Witch|F5A:y%5<:b$4v:o$5c;^$5$:K$5T;_$5+;C$53:q$
Colin|F7h:R$
Colossal Abomination|B5$<q$4c<N$4u<?$
Column Ornament|U<B6m$<36u$<67;$<S6r$<.7,$<[7($<F7@$<V78$
Combat Dummy|P,S'&$
Commander Jordan|F/M7k$
Conjurer Weinhaus|F7x;$$
Conquest Hold Berserker|F/132,.y3?+/@33)/-3I(/(3Z(/73C&/S3;%/F3L%/N2r%.s3;$/-3)$/D3+$.u3V$/73$$/C2K$/M2=$/^2j$/12S$/i3B$/72C$/e3^$/B2@$/W3a$/a3,$/W3I$/S2I$
Conquest Hold Champion|G/73l'/B3e$/J3p$
Conquest Hold Grunt|F0E3$%
Conquest Hold Legionnaire|F0R2>00G22%0<26%0b24%0k2?%0C2A%0Z1u%
Conquest Hold Marauder|F3g1r)3F1q)3:1n&3r1p&3R1q%3z22$
Conquest Hold Raider|F0U1;+0k14*001<(0a19&
Conquest Hold Skirmisher|F3A0K/3`/l)3l/x&3N0V&3q/h%3j/6%3l02%3K0J$3W08$3l/^$3V0C$3l/F$3X/2$3t/T$310Y$4#/G$
Containment Crystal|U=h@_%=;A#$=7A4$=*A_$=R@m$=$AL$>2@s$<pAZ$=?A?$=5AN$=i@{$=t@q$=v@U$>1A&$=tA-$=[A=$
Converted Hero|A<4?k.;t@+-<,@V-;5?{-;Z@S,<$@E,;N@L+;G@}+;7@O+;k?z+;`?c+<G@c+;S@*+<?@R*<.?w*<3@0*;mA#*;y?b*;k@B*;D@;*<%@j*;Z@=*;SA+);K?n);h@4(<%@3&;I@g&;p@^&;W?s%;@@+%<+?V%;x?{$;s@;$;<@h$;6A'$;L@5$<7@@$;Y@i$<?@'$;C@S$;.@I$;E?U$<<@^$<(@u$;6@5$;4@m$<2@k$;{?p$;}A)$;b@t$<Q@U$;2@_$<>@8$<9@u$;kA/$;k@m$
Copperpot Goon|G@M4i,
Coprous the Defiled|B:_=7$
Corp'rethar Guardian|B9m@-$:)>u$9p@H$:=?)$9V?}$9u?Z$
Corpulent Horror|A:nBI&9iB@&9TAP&9uAz&:cBT%9QAp%:BB?%9[AV$9gAs$:{BT$9LAc$9`A@$9`Aa$9gB&$9qB,$:2BD$::B[$9mAj$:;Bg$
Corrosion|A6-4r$
Corrupted Lothalor Ancient|8/q=B$/D=,$04=x$
Corrupted Rager|7/l<A(0%<Q(/x<?'/t<[%/z<i%/r<w%/f<9$
Cosmetic Albino Snake|U7p:3$
Cosmetic Black Kingsnake|U7s:4$
Cosmetic Brown Snake|U7r:6$
Cosmetic Cat Set 1/2|U7u:6$
Cosmetic Cat Set 2/2|U7s:4$
Cosmetic Clockwork Robot|U7i:R'
Cosmetic Cockroach|U7s:7$
Cosmetic Frenzy|U7p:2$
Cosmetic Frog|U7r:2$
Cosmetic Mechanical Chicken|U7j:Q%
Cosmetic Mechanical Gorilla|U7k:R%
Cosmetic Mechanical Sheep|U7j:Q%
Cosmetic Mechanical Squirrel|U7k:R%
Cosmetic Pig|U7u:6$
Cosmetic Prairie Dog|U7p:3$
Cosmetic Rabbit|U7u:5$
Cosmetic Rat|U7u:6$
Cosmetic Ribbon Snake|U7s:3$
Cosmetic Smolderweb Hatchling|U7q:4$
Cosmetic Totem Alliance Air|U7Y:H$
Cosmetic Totem Alliance Earth|U7Z:H$
Cosmetic Totem Alliance Fire|U7Z:H$
Cosmetic Totem Alliance Water|U7Z:H$
Cosmetic Toy Plane|U7h:R$
Cosmetic Turtle|U7u:6$
Cosmetic Worg Pup|U7s:7$
Covetous Geist|A2&67%1m6H%
Crag Steelbeard|G4>5R$
Crazed Indu'le Survivor|H0}=f$
Crazed Northsea Slaver|F(k.f,(d.l$(q.t$(K/L$
Crazed Water Spirit|75j1=&6/1&&5q0s&5H0Q&5N1&%6/13%5l1-%6&0r%5_1)%5=0i%6$1%$590N$530r$5j1J$5W0^$5U0r$5v1<$5k0e$6#1M$5H0=$5H0o$5W1<$5X0N$
Cricket|(&s.T$
Crimson Dawn Sailor|F@r:n*
Cruel Overseer|A82?O$8.?3$8I?t$8.?_$8P?I$8g?E$8-?D$
Crunchy|(6}Ht$
Crusade Commander Entari|G9P9o$
Crusader Brune|F8+1u$
Crusader Dargath|A823@$
Crusader Lord Dalfors|G9L9m$
Crusader Sunborn|G9L9l$
Crusader Whathah|F7$0&$
Crusader of Virtue|G9P9k*8c8H)8z8Q(9-8m'8p8j'9I:.&9'8O%9t9_%9V9@%8m8L$9H:<$848.$8g8Y$9f9y$8S8U$9M94$
Crypt Crawler|A.%H*'-SH'&-7H8&-mH/%.?H#%-uGv%.1H&$.+Gt$-LHa$-CHh$->H&$.3H3$-GH=$-mH&$.-Gi$-@HE$-GHV$-9HT$.=H1$-SH>$-5HD$
Crystal Wyrm|.6K:>$6R:U$
Crystalline Ice Elemental|756:d'5.;+&56:v&4v:}%5-:A$4o:F$5);G$5C;.$4t:l$5(:d$57;6$5B9P$5*:K$5+:1$
Crystalline Ice Giant|=4}8i%529-%5#9(%4o8x%4j9w%4y9i$5::p$5-9r$589L$4Z8g$549`$51:f$5G:f$4w:6$
Crystalweb Spitter|(:64t%:$5G%:94g$:45R$:/5<$9o5Z$:H45$9{5[$:A4A$:?5S$:94U$:.5&$
Crystalweb Weaver|(:75e%:85F%:=4X$:-5I$:756$:+4y$:94{$:O4>$9z5O$9r5g$9}4r$9{5)$
Cult Alchemist|F=z?<'>4?:&>)?D$=}?0$
Cult Blackguard|F>$>H&=w>n%>8>4%=i>I%=}>0$>)>{$>)>Y$>)>q$
Cult Conspirator|FA'>J&
Cult Plaguebringer|F3/Ex.3gEZ&3-Eo$34D-$3ZDb$3XEV$3jEN$
Cult Researcher|F>J>^/>I?#'>R>T%>C>T%>V?$%>T>d$
Cult Taskmaster|F>O=l%>N=y$>W=u$
Cultist Acolyte|A8b@$&8v?w%9-?_$9#?Y$
Cultist Corrupter|F=`;r'=?;i&=):g%<[:W%=I;M%=/;Z%=@;X%=X;}$=b;e$=A;x$<n;G$<f;?$=+;4$=U;_$<c;3$<w:^$=J;q$=c</$=B;?$=5:v$<W:m$=O;;$=0;D$<i:p$=X;T$=R;i$=6;7$
Cultist Infiltrator|F8ZEH)8^E3'8GE7'8:EA&8IEK&8jED$8vEK$
Cultist Necrolyte|F.9Gs'.CH+'.WH.'
Cultist Saboteur|F8sF.*8lF'$
Cultist Shard Watcher|F9y?R*9j?s':-?3'
Curator Insivius|-1ZHd$
Cursed Offspring of Har'koa|(5e-V$5v-I$6K-D$5y-i$6i.2$6W-Y$5Z-H$6B.3$6r-m$5{-9$5k-9$6v-I$6R.@$61.0$6<-z$5^-%$66-B$5{.$$6T.2$5j-s$6u.$$6T-f$6c-}$
Cyclothar|7.f,9$
D.E.H.T.A. Enforcer|G0CGV,
Daggercap Hammerhead|().*#%(3*#$*:*($)J)x$
Daggercap Hawk|(*;*B**.*g()q*M(*?*T&)w*a&*<*b%*#*;%)t*p%)_*y$*8*r$*&*x$
Dahlia Suntouch|A1t;>$
Dalaran Citizen|F85:N$7S:l$
Dalaran Visitor|F7q9:&7d98$7R95$7G9H$
Damned Apothecary|F>,?8&=w?6%><?@%>%?C$>4?1$
Danook Stormwhisper|F1+DF$
Dappled Stag|(7A9T%7%8E$7T:V$7E8;$7A:H$7.8c$6e8_$7c9T$6p9f$749,$85:w$
Dark Ranger|G)0)%%
Dark Ritualist|F?X=2)?S=D)?T<s&?E=1$?F<f$?I<[$?D=$$?V<Y$
Dark Subjugator|F<^>Q&<T>J$<V>>$<Y>g$
Dark Zealot|F?M<R*?O<m)?R=;'?J=5&?X=I&?A<Q%?Q<^%?a=5%?N=(%?a=,%?I<E$?@=($
Darkclaw Bat|(.9/[*-i/L'.(/O'.?/N&.E/7&.B/i%.M/v%.J/^$-p/U$-y.e$.N/i$.^/_$.t/l$
Darkfallen Bloodbearer|A2HBg$
Darkfallen Deathblade|A2-Bc'1_Bg'1hBY%2$Bo%1kBu%1wBy$1wBR$1tBn$
Darkmender's Ghoul|A<=DS%
Darkspear Dragon Hunter|F3^;?+
Darkspear Spear Thrower|G4v<;&5><$&58<=&5J<.$5^;q$56;s$4h<C$
Darmuk|B862Q$
Darnassus Valiant|F?U:[&?7;+%?f;=$?b;g$??;F$?c;0$
Databank|P>z55$>S5X$>O69$>D5I$>Q5J$>U5j$>K5}$>[63$>j66$>m5o$>j6T$>q5F$>X6P$>b5v$>v5h$>e5c$>g6A$
Datalore Smallsphere|F3S*F$
Dead Caribou|U/fD1$
Dead Death's Rise Vrykul|F<ADO*<MDM$<=DY$<ED=$
Dead Frost Giant|G;M2l$
Dead Iron Giant|G<G/k$<3/o$;w/n$
Death Knight Adept|A8R>()9[=T(9q=9&8K=}$
Death Knight Champion|A1V5)$2+5&$1S4e$1p5+$
Death Knight Initiate|A9Z=S48Q>(39s=73
Deathbringer Revenant|75#6w%4V7)%4`7$$
Deathguard Hemil|F,s&t$
Deathless Watcher|A.z.s&.?.N&.o.{$.3.9$.w.e$.1.K$/3.2$
Deathspeaker Kharos|F?O<Y$
Debbi Moore|F7[:G$
Decaying Ghoul|A603f'5_4/&5Z3k%5K4.%5k3d%5z3C%5^3X$6$4$$6B3l$5P3t$5s3X$6,3w$6*3R$5}3_$5M3+$5W48$604-$5_3=$5Y3I$
Decomposed Ghoul|A<X<FH<a<iD<x<`=<Y<V9=,<v8<@<A6<k<32<J<c1<l<n0<c<<-<{<:,=.<R,<:<_,<K<M*<x<P)<d<{'<B<Q'<q<v'<f<[&<m<b&<P<:&<8<N&<^<0&=2<b&=<<X&=$=+&=F<R&=><I&<z<k%=5<v%<m<C%=%<D%<I<7%<H<G$<N<m$<t<k$<5<d$<W<.$
Decomposing Ghoul|A)b*ko)p*pH)Y*w0)X*f))Z+#$
Decrepit Necromancer|F4}4}'4{4f&484[%504r$4p4s$4t53$4,4n$
Defeated Argent Footman|F6D/Z%6,/T%6M/3%6)0%$5Y/>$5t/h$6=/L$5o/V$5r.w$5p/7$6a/E$5h/D$6M/L$6&/&$5{/U$5k/q$6:/h$64/5$6*/q$5h/)$
Defendo-tank 66D|P2bF<*2MF[&3HFa&2MF(&2eFG%33Fy%2.FL%2RF?$3AF`$2XFi$3MFq$36Fh$2gFh$3.Fo$28F<$3IG#$2xF3$2`F*$2@F3$2LFp$3<F?$2CF>$2bFX$2hG&$2qG/$2}Fg$39FJ$2<Er$3*F=$3>Fp$3,G8$2nF2$2BF&$3.FV$2qFM$2:FS$2zFE$
Den Vermin|F.`IE*._I2*/OHn'.{Hw&.TI:%/>Hj%/)Hf%.vI,%.^IN$.lI3$/;Hw$.hHc$
Deranged Explorer|F+[.j,+r/%),6/1)+T.^(,'/9(+v.m(+b.u'+P.p%+u/3%+h._%+c.S%+^.?%+d.1%+U/>%+X/L%+L/m%,@/,$+j/.$+N.U$+i/Z$,$.0$+[/`$+w/?$+n/@$+y.G$+M/1$+y.8$+Z/.$
Deranged Indu'le Villager|F02<8%/i<+$/O=)$0<<X$/G<j$0M<s$0:<p$0*<s$/L<6$/M<N$0,=5$
Destroyed Siege Tank|P.vJo$-uJd$.;K<$.LJj$.}KC$.gK($.fKC$.KK#$-yK2$
Destroyed War Machine|U;O;g$;:<T$;^<%$;D<#$;J<C$;K<1$;W<c$;^;s$
Devout Bodyguard|G/574%
Dim Flathoof|F8[5t$
Dirkee|R;{5G$?,56$=l/S$=<5L$
Diseased Drakkari|A3B3''392N&303I%3%2p%3&2Y%3>31$3'2N$3/3&$3K2V$362y$3?3E$3E3>$3N2u$3?2p$
Disguised Crusader|F9$@1&
Disidra Stormglory|F7d:C$
Dispirited Ent|76}6I%7$6w%707;%6*8#$5q7O$5q6e$6S8D$6z8E$787b$6c8M$7=7R$7,6)$7=5x$5q72$7/84$
Disturbed Soul|A7F1v&791=&7E1g%781{$7'1s$771n$7W1e$781O$
Disturbed Taunka Ancestor|F>H0<(>>0s'>U0D'>C0S%>j0x%>90^%>[0i$>d0D$
Doctor Kohler|F?C=+$
Doctor Razorgrin|A3iER$
Dolomite Giant|=?381&?R9,%?:8$$?D9>$?J7o$
Dominique Stefano|F7y:f$
Dorian Fines|F8-:Y$
Dormant Vrykul|F/7.>4.b.&1.6.<,.{.t+.W.?).U.I'.b.M&.g.X&.{.[$.s.c$
Draenei Delegate|G-;G`'
Dragonblight Mage Hunter|F0Q:;+/Z:G+0O9e*/v9_)1;@9(0^@7(/K=`'02>j'/z<W'1K?V'1#@C'0v?C'0N?a'0u@.'/U=j&0(>V&10@E&/J=t%0+9S%/p<I%1J@*%0$:8%08:'%0:?'%/y9u%1-?f%0.:8%039w%/b:B$0/>Y$/U=s$0?>b$/D=j$0=>m$0/>w$0)<N$0I>o$0R@.$/i9H$0P?E$0J?=$0??:$0>?f$0H?n$0o?w$1:?s$0V?L$0A?F$
Dragonbone Condor|(0o9m+0H86)2L8B(/l7)(1M8U(2E:R(2^<['0S5<'11=/&2A=0&1F:c%2Z:-%1>:R%2%=1%4$8p%2i:-%2D<<%1e>[%/x8m%2(<t%0`5F%1i<K%0M8?$2>=*$0>81$1Z<C$1+=T$1:<o$1o=d$1m>I$0W5T$0g57$1F<F$1q>z$2{<>$1n?l$2$>V$0w<V$1j=H$2&=S$2w<U$1a<P$0J5G$0r<z$29<v$1e?D$19:`$1q?H$2h:;$1W<1$0G5.$2O<k$1i?z$2F<e$
Dragonflayer Berserker|F)S+9&)K+,%)Z+-$
Dragonflayer Death Weaver|F*$*_'*3*g$)t*Q$
Dragonflayer Flamebinder|F/M10(/X0u%/b1E%/:1#%/)0^%/*0s%/E0i%/L0s$/50h$.t0V$/e1*$/X18$
Dragonflayer Fleshripper|F)e*T')Z*g&)m*q%)_*}$)t*k$)R*x$
Dragonflayer Guardian|F(A,Z'(?,J$(4,S$
Dragonflayer Handler|F*'-V(*.-=&*5-G%)t-C%)v-Y%*#-9$*;-V$*E-X$
Dragonflayer Harpooner|F*#*>'*;*5&
Dragonflayer Hunting Hound|(*,(z')o({&*$(h&)c(c%)^)*%)u(p$
Dragonflayer Huscarl|F/h1:'/@1.&/G1;%/,0d%/30y%.w0N$/L1$$/c0{$.x0f$/+1f$/R0r$/)0K$/H0m$/T1@$/Q0h$/d1H$
Dragonflayer Invader|F)L*`+)S*N')J*L'
Dragonflayer Lieutenant|F*'*d$
Dragonflayer Oracle Corpse|U*N*D$
Dragonflayer Prisoner|F)K+3+)X+3+)r*m')q*v%
Dragonflayer Raider|F)N*f$*&),$)h*w$)A*.$)U(m$
Dragonflayer Rune-Seer|F)z(y&)y)A%*0),%)b);$*)(k$)j(z$)^)E$)m)J$)i(`$)V)%$
Dragonflayer Soulreaver|F)h*J$)F+7$)c*[$)_+8$)V*x$
Dragonflayer Thane|F*@*[%)s*o$*4*>$*1*N$***q$*0*c$*'*A$
Dragonflayer Thane Corpse|U*L*E&
Dragonflayer Tribesman|F*F*p$*+*E$)z*l$*4*>$*9*s$***e$)}*N$
Dragonflayer Vrykul|F)`*d))k*n&)i*X%)l*O$)c*v$)`*H$
Dragonflayer Vrykul Prisoner|F+0/T$
Dragonflayer Warrior|F*#(v&)^({%*4)7%)x(I%*2(Z%)T(h%)e(S$*()A$*9(p$)i(o$*<({$
Dragonflayer Worg|()N*Q&)J*`%
Dragonflayer Worg Corpse|U*M*F%
Drained Moonrest Highborne|A0g?a'0s?b$
Drak'aguul|F3{*X$
Drakegore|G318.$
Drakkari Bear Trapper|F9N/f%9F/7%9M.m$9F/X$97/9$9O.S$97/D$9?/)$9K/B$
Drakkari Defender|F4#.n*4$.;(42.V'44.d&3y.Z%41/'$
Drakkari Native|F6.1I&621V%6?1P%681D$661a$6B1<$
Drakkari Oracle|F3v*Z&4F*[&4Q*U%3{*S$4?+($4^*Q$48*g$4b*b$3{*H$41*x$
Drakkari Plague Spreader|A382{%333K$3.2V$3+3%$362M$3B30$
Drakkari Plaguebringer|B422T%403$%453/$452I$
Drakkari Protector|F4)*A'46+$&45*Y&4^*[&4C*N%3w*E$4W*z$3z*W$4H*{$4W*F$4S*V$49*i$
Drakkari Shaman|F0e3W'0s3R%1+3M%0s3E$0N2.$1%3B$0f3D$
Drakkari Shaman Corpse|F2>3/'2@3#$
Drakkari Skullcrusher|F9`2009@1l+9M1t)9Z2#(9=1z&9M1j$9328$9=28$9;2C$9-2A$
Drakkari Snake|(8z1L$9I0r$9$0v$
Drakkari Snake Handler|F9$0x%9&1I%911D$9X0z$920y$9O0p$
Drakkari Warrior|F0P2.%0o3_$1#3W$0n3A$0o37$1#3K$0l3R$
Drakkari Warrior Corpse|F2B3(%2@35$
Drakkari Water Binder|F5c0u(5M0`&5E0`$6/0v$5a15$5W0i$5w12$6+13$5;0h$5t1G$5F0y$5z0h$5x1($5O1($
Drakkari Witch Doctor|F4$.;%4+.u%43.9$4#.c$42.Q$
Drakuru Berserker|A5R24&5:1n$5$2-$5120$5;23$5T1p$5A2'$
Drakuru Blood Drinker|A5R23)5B1w'5/2(&5%2#%6A2v%5J1f%5j2#%5P1}%5=2)$4h1^$6,2u$6'2,$6S2t$6M3<$6E2[$5C2{$6X2X$6;2C$5}1z$4g1}$5t2v$5)1n$5S1o$
Drakuru Prophet|A5Y2%%643)%6<3?%6627$4^1k$6'2.$5B31$6;2z$4p1l$6)39$6R2B$5D1S$6B3*$5Y24$6Q2y$5=1l$5y1y$6-2y$
Drakuru Raptor|(593*%5;3{$573;$6A2v$6c2W$6N3H$533r$532X$5:2c$5s2k$5f2f$
Drakuru Shackles|U5*1q)5;2)(5F1u&4w1u$5)2)$591q$
Drakuru's Guard|A8q2a'8^2y$8{2v$
Dreadbone Construct|A1C5d.1M5{+1@5u&1C6)$
Dreadbone Invader|A1T4z'1Q59&1j4u&1y4a%1x4K%1M5&$1e4T$1d5-$1l5V$1x4n$1H4h$1S4U$1b4`$
Dreadsaber|(8IHl%8[H;%8kHE%6QHe%6KI`%7LGp$5pIO$8KGM$7WI?$7tI;$5dHu$7JIK$6iIA$8+HP$5yI6$74HL$7YIY$8_HY$7jIL$6AIT$4mH3$6,IU$7TI.$7zI/$7RGa$6THT$67I-$6*Hl$6HHJ$8'I$$7oHh$6%I`$8UHg$6iI%$6;HU$5qIa$63IK$7AHD$
Dreadtalon|)2K;M$
Dregmar Runebrand|G1m7>$
Drek'Maz|F9c-6$
Drikka|F/CJ*$
Drill Dummy|P-{GF%
Drogan Ironshaper|F-{*<$
Drunken Northsea Pirate|F&}.R)&v.A&''.2$
Dry Haystack|U;{8u&;v8:&;h8N%<?8K%;{8d$
Duchess Mynx|F?X@@$
Dun Argol Power Core|70^*&$
Duncan Fallers|F0K6R$
Durgan Thunderbeak|F-fG=$
Duronn the Runewrought|Q?-4f$
Dusk|20*CJ$
Duskhowl Prowler|(3a*Z*3^*l&4B*L&3?+=&39++%4#+*%4&+Z%29,$%39*R%23+,%3m*m$4;+5$2A*r$3l+4$3L*w$0M0$$34,'$2Q+5$4++0$4+*s$43+>$3E+i$3/+,$2#,'$3J,#$2V+,$3u+t$3(*7$22+I$3?,?$2B*-$1`)6$3%,'$2}+B$1},^$2X+f$3N+R$2v,K$3A,0$25,N$3L+@$3r+g$2a+?$3:+s$3_+T$2^+p$2e,J$2'+F$2P,0$3-*v$1_)+$1{+i$3t+=$3k*}$0o0'$
Duskwing Eagle|(*o,?$+F+f$+1+4$*e(z$),+I$*#-.$+.,V$*o-/$*t)J$+X+e$+4-e$+R.h$*V+v$*x.4$*S)*$)4+w$
Earthen Defender|F?>8#)>}8?&?G7y%>t8-%?B8S%?-8C%?78M%?@7q$?'88$??8>$?389$?H9*$
Earthen Elite|G=83A(=@3k'>/2#'=y24'>;1i&=X3U&>N1t%>Y2%%>T2.%>^4&%>j1w%>=47%>H3y%=S35%>f20%=O3p%>-1h%=q2;$=F3V$>@1u$>?2*$=I3F$>a1g$
Earthen Stoneguard|F?97[%?37T%?-7J$
Earthen Warder|F=R3h&=K3D&>'20%=:3<%=@3o%>[4&%=W3[$>j1v$>-1g$>H3{$>R2/$=?3G$=I35$=T34$=G3U$=w2'$>@2*$>620$>a1g$>61v$>[1}$>M1t$><48$=p2<$>f22$>V1n$=_3R$>@1w$>>1f$
Earthen Warrior|F4N,,.4[,/'4U+s'4[+U&4R+c&4m+y%52+Z%4b+p%4C,$$4J+[$4:,#$46+r$
Ebon Blade Commander|F7E>V'7;>=&7G?0%7K>a$7;>U$
Ebon Blade Defender|F>j@M(
Ebon Blade Gargoyle|F?F@0%?T@B$?:@8$
Ebon Blade Geist|F?V@$%?Q@/$?4@;$
Ebon Blade Initiate|F?W?}$?T@D$?G@/$?K@@$?c@?$?c@.$
Ebon Blade Prisoner|F=CBj&=XBT%;ZCm$>?BX$;-D<$<hC-$;yDW$<tB[$=IBH$==B?$;#CY$>XB#$=3B@$<ZBk$>$Bh$=0Bt$>@B5$;KD3$=@BW$>yB/$>WBs$=BBw$<GBx$:uDN$<tBl$=9C,$=QC#$=fBq$=VBh$<tBL$<HBn$=rBu$=BC1$=0C'$>kBA$;tDK$:zD_$>3BB$:cD)$;iD;$;?DN$;NCv$<WC*$
Ebon Blade Reaper|G7u>:*8$>E'7u>K%7n>B%7h>6$
Ebon Blade Veteran|F:iBg'
Ebon Blade Vindicator|F>p@L'
Ebon Blade Winged Defender|F>j@M&
Ebon Watch Guardian|G6*4p'
Edward Egan|F7z:U$
Eidolon Watcher|A?,@3%
Eisenfaust|=>F2^$
Elder Kesuk|F1YHX$
Elder Sagani|F1FH7$
Elder Takret|F1eHG$
Elemental Rift|79)/*$9-/n$8(.t$8D._$8<.s$9-.c$8r.{$8g.m$9%/V$8q/A$
Emaciated Mammoth|(2v8A%258E%3:8>$0C8Y$328L$1O:C$2B8e$2X9{$0^88$/{8Q$038E$0(91$1D:#$0k:)$0c9,$
Emaciated Mammoth Bull|(0h9`%1y:E$3V7}$268P$2h9q$1&9u$1w9x$2S9y$3^8T$1D:8$2K9g$2d8L$378>$2'8Z$1e:,$
Emaciated Mammoth Calf|(0C8Y,258F'1C:/%0g9_%2u8B%0w:5%/u91%2Y9y%1;:K%0i9,%0-8I$3/8P$398>$3l84$0k:)$1;9l$1R:C$0f8.$
Emberwyrm|B1X;S$13;e$
Emerald Lasher|7/R8{%/(8N$/98N$/M8[$/S8l$/+8y$/68}$/28W$/?8G$/A9-$/=8s$/C9#$/I8R$/K8v$/.8o$/H8f$/L8I$
Emerald Skytalon|(/88Z'/F8d%.u8s$/L8o$/D9/$.{8j$/M8C$/=8l$/.9*$
Emi|F7g:T$
Emperor Cobra|(7xEa'7BE<'6(FZ&5mF4&7;Fu%6#Et%7`EG%6JEf%6?Er$7&G&$64F)$7/Gh$70G-$5iG#$6TEn$6wE*$6.Er$61G1$6AG'$6MFb$7%EM$7=Dw$6$G0$77Ey$7iF.$6xEj$7?Fb$7BG8$78FV$5tFz$7RFx$7DEo$7@GR$7.Dz$7,FT$7^E8$7$Fv$7&E.$7LG1$6EFr$6(FE$8#F-$7'G9$7HGE$5tG2$79G/$7oEF$5bFB$5_FT$63Fo$6-G($
En'kilah Abomination|A2PBz%2HBi$28Bk$2<Bt$1fC-$1lC6$
En'kilah Blood Globe|U2wBL(3&BU$2sB_$2iBK$
En'kilah Crypt Fiend|A1zBM'2-BE&1sBi%21BL$2LB6$27B7$2PB?$2WB6$1nB_$2-B^$2SC($2@BG$2#Bb$
En'kilah Focus Crystal|U2aC:%2hB}%2iCC$
En'kilah Gargoyle|A1nBn&25B[%1{Bi%2SC;$2-Bu$1hB^$2jBr$2HBf$2TBc$
En'kilah Ghoul|A1nC?'1ZC1%2>C#%2/B}%2FB`%1sC+$1zBo$22Bg$2#C'$2SBn$2JBt$2IBh$1cC$$
En'kilah Hatchling|U1sBn-
En'kilah Necrolord|F/uJw'/RK$&0&JN%/}Jo$/jJk$/tK-$/eJb$0%JY$/DJw$/dK,$/tJL$0(Je$/aK=$/fJz$
En'kilah Necromancer|F2zC5&22C3%2?C1$
Enchanted Tiki Warrior|U9c-P(9Q-P'9Z-:'9o-D'9v-3&9D-N&9M-9&9G-i&9`-$&9T-i&9q-V%9c-o$9y-?$9n-$$9h-,$9t-m$9g-`$
Enchanter Erodin|F81:'$
Enchanter Isian|F7Z:c$
Endora Moorehead|F7Z:`$
Enraged Apparition|A1O6E&
Enraged Fleshrender|B=,=f'=m>)%=B=M%<}=u%<v=0%=J>8%<i=g%=K=k%=F=y%<l=u%=e=p%=<=3$=7>+$=H=<$
Enraged Mammoth|(92,<&8o,l$8x,_$9B,^$9#,G$9%,j$9A,H$90,R$8t,>$9;,l$
Enraged Tempest|74/J#'4?Ij&4)Iv%4/I[%3yI[%4<J'$43Ik$4#IF$4-IO$4DIY$4;IO$3{Il$4DIE$4LIN$
Entropic Ooze|U2$0A,2G1F+2I17&2&0L%1v07%2<18%210R%2;0d%251K%1q/@$1k/[$2%/C$1Y/?$1u/X$1S/1$1o/I$2-/Z$2+/M$1}/g$
Eternal Watcher|7;Q4p$
Exhausted Vrykul|F;34m&:e4o&;+51$;(4v$;'4I$:i5'$
Exodar Champion|F?F;b$
Exodar Valiant|F?T:Z&?f;'$?b;f$
Expedition Deathguard|G-<0,)-?03&
Eydis Darkbane|D?H;($
Faceless Lurker|U7o=}'8)=d&7d>5&7s>-$7s=e$7C>@$7Q>=$7_>@$7N>N$7k>V$
Fallen Earthen Defender|F?*8/(?<9.%>v8Q%?(8g%>w8-$>y8:$?68x$?T8%$?98k$>n82$?)8L$?G8^$?/8_$?88;$?;7x$?D8'$?=8C$>x8F$
Fallen Frostborn Warrior|F=F/Z$
Fallen Hero's Spirit|A=P?W&=9?h&=A>v&=??S%<k?9%=_??%<y?'%<v?>%=C?d$=1?3$=&>m$<k?J$='?0$=6>}$=P>i$=)?G$=d>}$=>?7$=B?u$=%?R$=U?3$=S?$$=T>s$<l?)$=<?C$=H?B$=[?+$=D?*$=0?>$<_??$
Fallen Spiderlord|A8e>H$8H>A$
Famished Scourge Troll|A412RO403$84-2Y%473,%4-2?%4#2K$3z2X$4*31$3n3'$3u2s$423;$
Fanggore Worg|(/H/Y',j/z&-c/{&,@/I%,8-o%-^.`%/(0+%/R/o%/?/i%,W.h%,E.%%-/.;%,E/W%.j08%-I/x%,H.z%,_.-%-`.(%,p-m%.40<%-</{%,G/<$-,-^$.R0N$,F.Z$,k.a$-)/q$,C-e$/D/z$/>0($-Y/X$,9-Q$/d/r$,b/m$-b.7$-X-w$/4/t$-L.b$-}0($-n01$,o/l$.E0A$,d-z$,E/1$-M/V$,G.L$,3.,$,R-t$,I.6$-[0,$-9/h$-&/g$,&/%$-'-t$/%/p$,p.Q$,S.w$-G-o$,W0%$,`.U$
Farshire Militia|F.IGb&.mG[&.3G5%.@GI%.YGa$
Farunn|(8IFN$
Father Michaels|F4/,c$
Fearsome Horror|A.}.v'.8.<'/'.c&/8.>%.c.R%.s.X$.W.+$
Fengir the Disgraced|A'6*d$
Fenrick Barlowe|F0M6h$
Ferlynn Windsong|G-vGC$
Fern Feeder Moth|(3o-?'2r.S&3*,j&3x-}&38,t&4*-l%4@-I%3-,R%43-}%3t-p%3g-3%47-Y%3z-X%3E.)%3h-o$3c..$45-E$4;-u$3`-&$2a.3$3G-2$2x,o$33,a$
Festering Corpse|F9aBH)9hB<':-A_'9{AQ&:-Ao&9oBJ%9XB>$:6Ab$:#As$9nAu$
Festering Ghoul|A3_EM&3-F(&3=Ej&3'Ee%3AF$%3/EH%31EY%2zEH%2}F$$3jEP$3gEd$3uE{$3RE:$3dE{$3-Ep$3dE;$3ME`$3uEZ$3SF#$2{EY$
Fiend|2,S'&$
Fiery Dancer|75m8N+5v8M%5r8A%
Firehawk Mariner|FB/;z,
Fizzcrank Airman|F2}Ge(2lGW'3+Gp%35Gz%2uGS$30GJ$3<GR$3$GO$
Fizzcrank Bomber|P3=Gk$
Fizzcrank Engineering Crew|F3'Gh%
Fizzcrank Mechagnome|P3?G8'3*FH%3=F6%2iFa%2#F;%2yG,%3-G0%3MG.$3DFs$2aG?$2pF+$3?FD$
Fizzcrank Pilot|F3.GX$
Fizzcrank Watcher Rupert Keeneye|F30Gc$
Fjola Lightbane|D?N;($
Fjord Crawler|(-(0f(.-0}'+}0L',50^&+{07&-S13&,;0K%+u0(%-n0w%*o0(%.51($-10k$-y0z$+306$.@1)$+K0.$-B0`$*Z/n$+o/u$+`/v$-61($-_1A$+^/g$.O1($.E0i$,.0P$-g0l$,,0?$.@0q$,-0-$*c/v$+<00$*Q/f$,U0q$*{03$.G0z$+*0?$-:13$-L1S$+f/n$
Fjord Crow|(,E($',<'p&,A'_&,P'Z$,B'S$,%'a$,-(-$
Fjord Hawk|((O'o)(h(x')A'q''V(k'(q(L&),(7&'h)-&(Q(>%)['w%(T)1%'p(d%(9(o%(E(Z%(%)-%(C'Y$(}'[$(o(9$
Fjord Hawk Matriarch|((c'.%(C'7$(<'D$(+'A$(y'6$
Fjorn|G;^.7$
Fleeing Cultist|F0rBw&
Flying Fiend|A8T2`.8d3%)8D2T'8I2d&8j2W%8Y2o%8B2B%8Q2V$8g2h$8l2r$8x2k$8s2_$8q3#$
Flying Machine|P6wF(%
Focus Wizard|F0-:8/049{,/`:A)/w9z)0L9h(0P:9(0%>s'/x9['0@>W'0B>t'/w<Y'0)9r&/q:.&0=?,&00>`%0*>Q%06>l%/y<J$05>z$/H=h$0)<M$
Footman Chuck|F-fG>$
Footman George|F-gG>$
Footman Hordum|F8-1w$
Footman Rob|F-fG>$
Fordragon Armored Gryphon|(4Z=1(
Fordragon Battle Mage|G4f<J$
Fordragon Battle Steed|)4(</%48<L$4Z<b$4d<I$4L<W$
Fordragon Carpenter|G46<j.4F<O(4Q<u'4%<7&4F<h%4I<Z$
Fordragon Footman|G4Z<a*48<d)4-<.'4P<M&4`=*&4c<K&4O<_$49<S$
Fordragon Gryphon Rider|G4^<g'4[<u%4Q<X$
Fordragon High Priest|F4Y<c$4`<H$
Fordragon Knight|G4(</%4M<Z%4Z<b$4d<I$
Fordragon Lumberjack|G4?<j$
Fordragon Marksman|G4I<Q)4P<^&4Z<d&42<o&4D<c%4R<w%4.<+$4d<I$
Fordragon Mason|G4)<;$
Fordragon Medic|F4;<[$
Fordragon Peasant|G49<o$
Fordragon Sentinel|G4V<c&4L<G$4.<P$4-<-$4d<L$
Fordragon Stallion|(47<U'
Fordragon Stormtrooper|G49<k(
Foreman Swindlegrin|F7lGo$
Foreman Thaldrin|G:}>8$
Forgemaster Damrath|F4s+t$
Forgotten Captain|A/c5S$/H4j$/C5V$0-6/$/L6P$/Q5g$/76O$/{5:$
Forgotten Depths High Priest|A:I9r%9s:8%;1:>$:q:_$:l9c$:r9m$:X:}$;@:)$:l9}$:a9i$;A9x$:k:M$:::6$:u9v$:g9r$
Forgotten Depths Slayer|U8g8y%9#9)%9-8}%978p%9?97$989-$9C8z$8X8w$8`8h$9.98$8x93$9M9&$
Forgotten Depths Underking|A:*:9$;1:>$:L:($:@:R$:<9l$;1:Z$:N:D$:X:}$;_:9$;>:6$9x9u$;':a$:.9d$9S:>$
Forlorn Soul|A)4/*$)-.t$)%.}$
Forsaken Chemist|F1v=,&
Forsaken Corpse|F,L'm&,.'j%,;'t$,F'y$,E'Z$
Forsaken Crossbowman|F+n'.-+^(J*,w'M&
Forsaken Deckhand|F+}&.4'U&S4+e&:/+b%y&'K&a%'_&U$+n&6$
Forsaken Plaguebringer|F*&,H))c,E(*A+n&)P+k&)e,9%*+,@$
Forsaken Prisoner|A/K7j&
Forsaken Recruit|F,t&t&,}'&$
Foxy|(+D/5$
Frail Construct|E4u<='5+<T&59<m%5'<{%4q<q$5+<c$
Frenzied Gargoyle|B4u<q&5*<n%4i<V%54<w$4d<L$
Frenzyheart Berserker|G6$Ec'64EG%6-E<$69E5$5{E@$5tEX$
Frenzyheart Hunter|F5>I,-5AHf+5MHT+4vI;*5RI<(4zI+(5CIB(5$H{'5FIS'50I5&5>Hs&5FHI&5II0%5UHJ%50I'%54I>%4vIG%5dHb%5'I;$5?II$5AHX$5cI2$51IH$5VHl$5vHW$5^IL$
Frenzyheart Pup|F6>EA'
Frenzyheart Ravager|F5GIR85CHb/5BI).5NHQ,5=Ho*5DI9*5+I<*5#I0(51I.(5WIG(5QI5&5GHG&5THJ%5vHZ%5:I#$58I:$50IE$5*I$$5aH`$5WHk$5dHx$
Frenzyheart Scavenger|F:6G3&9zG#&:*GB%:2Fs%9{GR$9oGB$9lG.$::GH$:%G4$
Frenzyheart Spearbearer|F:*G%':%G=&9oG>&9oG3$:2G0$:?G8$9qG%$
Frenzyheart Tracker|G60EA(6$EJ%6@ED%5[F%%6$Eh$6-EQ$6BE2$
Friar Tuskus|F0*EK$
Frigid Abomination Attacker|B1q;%&1Y;d%1e;/$1V:x$
Frigid Geist|A1h;V$2.;($1y;_$2+;<$
Frigid Geist Attacker|A1Y<'*23:N)2':_&1x:h%1V:y%
Frigid Necromancer|F1u;K&2#;6&2(;C$1a;a$1j;7$1Q;K$22;0$2*;`$1a;E$
Frigid Necromancer Attacker|F24:M$
Frigid Proto-Drake|-<'22%;O2T%;S2J%<42@$
Froggle|(?8:T$
Frost Nymph|F-E*('-N)y%
Frostbite|(=@5W$
Frostbitten Corpse|A9%CR38{Ck38FC%-9+Cb,8RC:,8mC;+8qCU(9.Cw(8xD;(9>C2(8^C.(8tCb'8BC2'8:Bx'8dCL'8xCJ&8pCs&8xD*&91CV%8TC%%9&Cy$8JBq$88C4$8XCI$8:C+$
Frostborn Axemaster|G:17k):*8-%:@7z$
Frostborn Iceshaper|G:684$
Frostbrood Destroyer|V998f$9#9-$8o8z$8V8h$949&$
Frostbrood Matriarch|B:i?w%:U?S$:=?k$:N@0$
Frostbrood Sentry|A;R<>$<+<H$;W<&$<,=)$;n<a$;l;k$;R<N$<$<-$<$;q$<[<X$<^<J$;o<8$<><`$
Frostbrood Spawn|A<e:j$=1;=$=3;o$=J;r$=};4$<F:F$<I:u$
Frostbrood Whelp|A=E;>&=C;w%=3;n%=8;U%=X;}%=R;C%=k;y%=&;1%=@;L$=7:n$=9;2$=[;L$<S:j$=-:t$=P<($<r;A$<Y:O$=j;P$=7;F$=^;i$<`:b$<h:{$<v:j$=d<7$<i;D$=e;X$=[<0$<l:X$=/;%$
Frostfang|(8Z5S$
Frostfeather Screecher|F;06B%:B8I%:N8M%;:6L$;F7S$:t8,$;<6h$;E7,$;Q6n$9n6($:f6<$;+7z$:w6P$;37n$
Frostfeather Witch|F;&6O%:_8c$:b8+$;77i$;S7I$;A6M$;37G$;36X$;870$:g8:$:I8D$;L7U$9l6N$:r6U$;766$;'6@$:X8W$
Frostfloe Rift|U>j19'?'1D'>r1A$>w1M$
Frosthorn Kid|(0X+5%.d*M$
Frosthorn Ram|(/Y)e(07+x(.;-,'.z)F'/F)D'.5,P&.S(0&/3*,&.A(V&.v+Q&/)+=&/t)b&0G+E&.V++&.w)Q%.2,r%/W+i%/>+H%/C)[%/z)D%0W+7%.4)>%/)*%%/3)[%./(b%.c*.%/9)m%.s+0%.u)a%.X*c%0U+}%/P);$.?-4$.E(2$.7(n$05+X$/F*%$/o)W$.B,T$/s*#$/*+Q$/$+%$.3)N$0o+a$.'*X$0Y+G$..)0$/Z)8$0J+b$.R*M$0i+<$.e+9$.((k$.l+x$/I*;$.q*%$06,/$0I+R$/-*i$.>)U$
Frosthowl Screecher|A82D1*8tCD)7zD:'9;B}&9)CF&8{CU&8vBy&8lCZ%7nC4%8dC?%8`CL%8,D<$8zC*$8QC.$7_D5$9:Bo$7uDD$8`CY$8`C2$8,Cm$9,Bx$
Frostpaw Shaman|F14.*$2m-R$1W-`$
Frostpaw Warrior|F2c-e'1J-N'2m-0&1<-u&2V-2&2u-S%2n-l$1:-_$32-P$2o-A$2z.#$17-T$1a-1$2e-}$2y./$1[-G$30-v$3&-m$2G-u$2O-Q$2k-P$
Frostskull Magus|A<d<E)<F<T'=-<J'<Z<h'<V<.&<;<D&<p<h&=A<S&<V<T%<P<D%<G<G$<`<8$=#<a$<6<q$<A<i$<z<x$<><($<s<R$<I<s$<f<,$=(<:$<l<5$=*<W$<x<<$<5<S$<R<x$<u<F$
Frostwing Chimaera|()n/S&(<0$&*)02&((/o%([/t%)i0#%*1/l%(;/n%*50.$([0)$(L/l$)d/n$)s0*$)l/a$*.0&$)s/o$(M/}$(A/W$(3/e$*&/i$(4/X$)r0=$
Frostworg Carcass|G;?2{$
Frozen Earth|78g/$&8S.u&9'/e$8{.j$8k/I$96/v$8l.i$8}.z$8N.j$8Y.m$7o.{$8J.Y$8;.X$88.i$8&.k$8B.x$8}/W$
Frozen Elemental|710AI*1?AM'1/A;&1;A'&1*Ab&0rAa%0:Br%1-A/%0+BX%1$A(%/{C-%0-BI%0CBK$0cAx$0xAS$0:B^$08C<$0,C2$0FB[$0OBV$0,B}$0#C8$/yBo$0XBD$/sB}$0WAd$
Frozen Orb|7;z5J';H5B&;Q4o$
Frozo the Renowned|F8(:[$
Fumblub Gearwind|R2wFf$
Galkara the Assassin|F7V:U$
Gamlen|F-uGS$
Gammoth Tender|F.lI$'.vI($
Gammothra the Tormentor|G.GIF$
Gar'mak|)24<m$
Gara Skullcrush|F/?J1$
Garg|F273($
Gargoyle Ambusher|A=1=i(=A=6'<[=p'=7=*'='=L%=B=J%=.=8%<y=s$<x=/$=R=W$=.=$$=5=Y$=D=_$<f<}$=/=t$
Garhal|F:v4^$
Garm Invader|F984b.
Garm Watcher|F9Z3v%9p3n$9f3n$9E3u$9549$9`3d$9M4$$9-42$9Q3_$
Garwal|(/#/w$
Gatekeeper Melindra|G7R;N$
Gautter|F&v.@$
Gavin Ward|F.>*3$
Gawanil|F72.^$
Geen|G7@EQ$
Geffon the Unruly|F8,:6$
Gelrynd|F-uGR$
General Cerulean|-2xLL$
Ghostly Sage|A2NHl(2hI.'2eHc&2NH{%2nHv%25H}%2WHu$2XI,$2DHb$2aHn$26Hc$
Giant Tidecrawler|(->'1(-9&w(-_'*'.3'5'-1'3'-b'6&-s'B&-H'(%.+'C%-U'8%,{&m%-}''%-'&}%-4&n$-.',$.&'<$-m'&$,H&^$,R&f$*Y&)$.>&w$-G'A$.7&n$+3%{$,8&^$-x'6$,G&p$*A&2$,0&R$,W&[$,A&T$-L&n$,>&e$.G'%$.>'6$-g'G$..'&$.''L$*L&+$,d&e$
Gigantaur|G/n:b$
Gimorak|(=z3v$
Gjalerbron Prisoner|F.f.I+.o.Y+/*.U&.W.B%/2.M%.g.z%/-.2%.D.X%.m.L$.a.R$.t.B$.u-t$.7.?$.r./$/$-x$
Gjalerbron Rune-Caster|F.n.^&.k.G$/,.1$.E.X$._.R$.y-s$.l.u$
Gjalerbron Sleep-Watcher|F.B.Z%.h.}$.z.x$/$-s$.a.B$.,.P$/..5$.q.[$.r.0$.i.W$.o.J$
Gjalerbron Warrior|F.n.D(.L._&.z.L%.*.O%.o.N$.w.V$.r.s$.[._$.[.K$-x.P$.W/-$/1.$$.5.X$.Y/7$.K.L$.A.x$/).=$.[.i$/(-x$
Gjalerhorn Scavenger|F.J-K(.T-<%/&-$%.z-E%/2-4$.p,{$.v-3$.e,n$.h-B$
Gjalerhorn Worker|F.R-F%.N-P$
Glacial Ancient|71TMA$35LX$1kKu$2#ML$2bKg$1HLh$2-M.$28Lx$21K9$
Glacial Bonelord|A8M?{$9&@%$8B@*$8k?o$9F?U$9=?c$8Z?w$9N?I$96?Y$8z?N$
Glacial Spirit|74jA[%4$?J$4/?T$6'B)$5'>H$4uAO$4G?>$4U?1$5GBg$5IC,$4qAh$5VBj$5fBv$6<B$$4zAZ$5}Ap$4yBR$4eB4$59Bv$4=?5$5oBn$4HA.$5KAf$4{>s$4OB&$4N?V$5rB,$69B2$4a?$$5>Ad$4V?x$4nBK$4A@P$4S@<$4x>`$4X@0$4iBa$5$@[$50AX$55>:$4-A$$5,B^$5-Ae$5jBU$4EA9$5yBh$4D@D$4FAY$4WAk$4R@N$4VB/$4p>{$59>N$4B?N$4T?f$49?A$4RA^$49A.$4GAG$50BQ$
Glacion|B.L./$
Glen Roberts|F+:/P$
Glimmer Bay Orca|(3YJ1$3PIw$4GJ2$4*J>$3[J=$3@It$
Glinting Dirt|U70Ey(7$E2'74EO'74Dz'7IEf'7&F+'7RE$'6{EU&7YEw&6pEc%7CEA%72EF%7eF-%7VF,%7XE`%7@Eo%7HF#%6}Dv%7oE`%7KEq$7#EI$7cEi$7eEU$8)F'$6uEo$7-E($7XEC$8'Eb$6bDp$7qEt$7vET$7lF%$7LE4$7_E5$79Dp$7uF>$7hE?$7wED$7vF-$6nD}$7;F$$7?E8$7TE:$7VEj$7LF.$6pDn$7REM$6lEs$7fEK$7BE$$7*Ea$7#Eh$
Glonn|B8VC8$
Glrggl|(40Jb$
Gnarlhide|F8b7b$
Gnome Diver|U7u:7$
Gnomeregan Champion|F?E;c$
Gnomeregan Valiant|F?W:[%?`;l%?@;E$?0;#$?:;+$
Goblin Prisoner|F:Y5U%:f5I%:65E$:A5F$:N5I$:t5W$:D5j$:I5s$
Goblin Sapper|F8U5X,
Goblin Siege Engineer|F/>Iy-
Gold Mage|F7`:>$
Gold Warrior|F7_:<$
Gondria|*73.$$8O-%$8z+r$5^-E$8{-{$6G+j$
Goramosh|-0v?j$
Goremaw|)4=(L$
Goretalon Matriarch|(9}Ds$
Goretalon Roc|(9mE5'9kE$'9xEB&9aEE%9[Dy%9VDk%9WEV%:$EP%9dDp$9FDl$9ME-$9CD_$9XE/$9PD{$
Gorloc Dredger|F1zDA&19Cg%0RD1%2)D)%1kD>%0:D$$0PCo$0aD#$0jCj$1oCe$1MCw$1xC_$1DCo$1oD*$1^D=$
Gorloc Gibberer|F/nFt%0lF=$0PE0$/AF{$0'F`$0BDq$0iEX$0?ET$/1Fw$/cG#$0=Dh$0iEM$0)G,$06Dy$0rEd$0yEk$0mEv$/&Fz$04E;$/TG-$0-E/$/FG.$/dFh$0aEe$
Gorloc Hatchling|F70EX%7=Eb%
Gorloc Hunter|F1jD5&2'D.&2#Cb&15Cm%2,Cw%0YD8%1ACj$1nC}$0IDb$0mCl$26D'$1bD*$1QCq$1ZCl$1pD?$0CDH$0UD+$
Gorloc Mud Splasher|F0HCw'1xD;&2-D&&1lCi%1hD$%0?D'$11Cf$1ICt$0CDM$1gD<$1;C^$1wCc$1:Ct$
Gorloc Steam Belcher|F06Fs&0GEJ&0^FA&0:E;%03Fz$/,G($0gEr$/(Fw$0ME%$0CDh$0ZE_$0HE0$0GDq$0REd$0`Ez$0RE0$/JFt$0iF8$0UEn$0jE}$0jEc$/nG%$
Gorloc Waddler|F02E*&0dEn%0LE,$0GG,$0%Fn$00G1$/vG&$0@E8$/)F`$05Ft$/xFv$/IG#$/2G%$/GFi$0fFB$/SFy$0GF}$
Gormok Zealot|F?0:h*
Gormok the Impaler|I?$:k$
Grand Admiral Westwind|I<TFL$
Grand Magus Telestra|G0;?R$
Graymist Hunter|(091^)2T1O)1J1T&2)1n%1i37%2>1^%2x/%%0`2s%1+2m%1@1b%1v1i%0;1h$/^2H$1`2{$1d3+$1y1w$1A3E$0s2.$0S2^$1[3I$2_,i$1{2'$1z31$2V2N$2N2D$/P2E$2T28$283H$3*1F$1k1y$2O,j$2.1f$2%3E$1Q3;$2#3&$1S3-$
Great Hexer Ohodo|F84:=$
Great Reef Shark|(-}Fm%'c/R%'=/v$'7/R$'</e$'P.<$(1.-$-rFv$'Y0*$'a.R$&g/J$',/u$'x./$&4.N$'r.l$'X.D$
Green Mage|F7^:;$
Green Warrior|F7`:=$
Griegen|C6C3*$7d4s$5o3@$5k3t$713[$6F4E$6F3g$
Grimes|F8z51$
Griselda|(2x+/$
Grizzly Hills Giant|=5b+9(5O*t'5r*}'5C+*&5V+'&5z*l%5M+6%5g+/$5>+5$5y+)$6J+5$5y+9$6:+4$6>*i$6V+%$60*l$5t+H$6H*{$68+$$
Grocklar|>/b22$1G3Z$1K2E$/y3C$1F1d$2c3d$
Groll|F/8J6$
Grove Walker|77f9_%7U9Z%7^:3%7B8f$7D9M$7F8B$6g9p$7l:X$7u:Q$7.:K$7l93$738h$7)96$6u8W$82:o$72:*$
Grumbald One-Eye|F1*+O$
Guardian Serpent|(4Q*j%
Guardian of Zim'Rhuk|896.H%9&.I%8^.M$99.4$8m.a$8[.Y$8Q.K$8s.-$8H.E$8q.<$9*.<$
Gundrak Bat Rider|F:4,:$:>,3$:++g$9z,%$;,,%$:0,+$:1+}$:0+,$:`+1$
Gundrak Brute|F9y,2%;2+V$9l+p$9C+s$9E+j$9n,Y$:t+P$9W+^$:S+s$9T,,$:$+u$:e+D$:g,7$:z+8$8u-`$9L,{$9[,l$:6+s$8k-T$9N+a$:g,H$;2+J$:T,6$:6+b$:n+8$:%+c$
Gundrak Fire-eater|F:d,;':1+m':W,>&9k,(&:)+l%9d+f%9J,$%9a,,$:?,6$:=+j$9{,-$9H-'$9w,9$:o+J$:z+U$
Gundrak Raptor|(:e*S%:J*S%;H,*$:D,f$9n+F$:F+3$;9,R$9&+w$97,%$9U,=$:;*_$:`,f$:3,c$:y,c$;J,J$:I*s$9D,6$9l+.$:*+>$9>+`$9f,:$9C+V$9`+@$;T,$$:B,W$:z,M$
Gundrak Savage|F:(,7&;1+c%:c+8%:K,-%9t,1%:>+}%:3,?$:k,7$:H+t$:>+j$99-5$
Gunnar Thorvardsson|F+Q(_$
Gwendolyn|F(W'h$
Hailscorn|D91CY$
Halefnir the Windborn|8>*3{$
Hamat|(2XDb$
Hansen's Warhorse|B0469$
Har'koan Subduer|F6<-s&6H-g&6Z.)&6A.$$6T-k$69.>$6`-e$6c-K$6G-M$6m-U$6E.J$
Harbinger of Horror|B9i?v$:)>J$:/?0$:&>k$9a@C$9n@a$
Hardknuckle Charger|(5vD)&5vCv&6GD{%6/Dw%6#D[%64CU$6*CZ$5}D@$6/DE$6-Cm$6OE/$5mC^$6(CO$6(DM$
Hardknuckle Forager|(61Di,6/CD)5}E/)5cE9&65D1&5UE;%6;D$%5uE<$5KFS$5IFH$5rDB$5HF>$5KF4$5BF$$5NF$$5wEH$5bEI$
Hardknuckle Matriarch|(5nCt$
Harkzog|I?A:T$
Harold Lane|G0[Hi$
Harold Winston|F7z:Z$
Harpoon Master Yavus|F)[)I$
Harvest Collector|P.QGE*.EGb'.TGM$
Hath'ar Broodmaster|A6Z/&$6d/M$6^/@$6?.v$6P.z$6l/:$6E/$$6K/-$6M/;$6V/0$
Hath'ar Necromagus|A5`.1%5b-p%5Q.-$5'/8$5R.B$53.S$5'.t$4d.{$5(/($5v.*$5A.c$
Hath'ar Skimmer|A5T.u&55.Y%5[.k%4}.s$58.G$5*/)$4}.`$5>.x$57.f$4w/'$4{/5$5@.Q$54.y$5>._$5/.O$4h.v$
Heb'Drakkar Headhunter|F8*-j&7j.'%86.*%8:-W%8R-Z$7y-Z$8--A$8%.,$8=-:$7m-h$7z-N$8,.4$8J-.$7o-v$7l-Z$8R-3$
Heb'Drakkar Striker|F89-v'8).#%7u-o%8[-A$7r-R$7}-?$83-*$8L-K$7u-d$7c-`$8*-R$8J-<$7w-y$83-;$
Heigarr the Horrible|F.zEt$
Heldgarr Steelbeard|G-uGC$
Helga Rumsbane|F.0)s$
Helpless Wintergarde Villager|F1n4k%2-5T%2>5w$1J4l$1{5D$1k5B$1z4w$1T5$$2.5E$245y$2<5k$1`4{$
Herald Beluus|F?>;#$
High Cultist Zangus|F1m>=$
High Deathpriest Isidorus|F0[C($
High General Abbendis|G.n7U$
High Priest Talet-Kha|A2%B>$
High Shaman Bloodpaw|G/B4J$
High Thane Jorfus|C9kA}$8g?A$=2;P$
Highland Mustang|(5i+a15C*p/5,,6-3c+v-3k-?,5[+o'3r-6&3i,9&5Z,*&5P+n%4j,;%4t,E%3c-:$5`+V$4v,^$5R,0$3i-($4O,B$4f,_$3Y,($3_-'$4^,M$5>,%$4L,O$5M*b$5`*l$5x+Q$5W*[$5&,R$
Hildana Deathstealer|C<YC#$?=AR$:V=[$?$BU$
Hiren Loresong|F?d:N$
Homesteader's Pack Mule|(.4*.).>*4$
Horde Conscript|G1Z<'-1Q;s%1[;p$
Horde Infra-green Bomber, Parked|P=a>L$
Horde Infra-green Engineer|U=`>L$
Horrified Drakkari Shaman|F4W2i$
Howling Cyclone|7/i)q$0%){$06)3$/u)0$/8*:$0/)Y$/d)($03*'$/v)`$09*/$/K)*$/R(y$
Howling Wolvar Chieftain|F+p*u$
Howling Wolvar Lookout|F,0*d&,#*I%,^*e%+[*d%,*+$$+z*_$,&*s$+a*>$
Howling Wolvar Shaman|F,'*y'+u*v%+[*<%+}*_%+p*O%+o*r$,)*n$,Z*c$+b*L$
Howling Wolvar Trainer|F+c*N)+P*S'+T*<'+w+'&+n*[%+i*n%+y*h%,**R$,Q*e$,.+%$+k*=$,+*t$,B*f$
Hozzer|)'(.n$
Hulking Abomination|A:>;p%9p;B%9i<#%:W;V$:W;f$9t;d$9b;e$::<8$:$;Z$:L;K$9E;{$9o;l$:^;7$:J;`$:=;O$9};m$9u<&$:l;=$:Y;G$
Hulking Atrocity|A484f&505*%4w4r%4y56$4}5*$5,4v$4q4f$4f5$$4q5#$454W$5.4e$
Hulking Jormungar|)4S9W%4{9=$4g9$$4u9i$4j98$4o9I$
Hungering Dead|A155:f1C5C?115/0175K+1;5P)1K5?'1-5?%1=54$1n5?$
Hungering Plaguehound|A<oAG'<mAY'=l@W'=@A;%=*AO%=L@y%>8@g%=t@R$=:@w$<}AD$=jA@$=eA*$=4AC$=%Aj$=uA3$=[@y$=T@d$=KAB$=)A=$>%A($
Hungry Jormungar|)?4;R&
Hunter Kanneg|G6#EE$
Hyldnir Overseer|F:x4[&
Hyldsmeet Proto-Drake|(<p7+-<k6v';E3^&<k78%<.7E%<#7B%<x6r$
Hyldsmeet Warbear|(:}3w(;%3m&
Ice Elemental|7-7)m(-K)c(-a)p&-Q)n&-9*+%-;)y$
Ice Heart Jormungar Feeder|(59:e'5.:i%5(8}$5w:F$5I:b$5<:E$5?:T$5Q9F$4t:+$549V$4v8x$529<$5?:s$
Ice Heart Jormungar Spawn|(57:J&5I:l%5?:w%4z:d%5N:`$
Ice Revenant|71W8/&1F8(%1384%1I82$148'$1L8?$1Y8;$
Ice Serpent|(0o3g%0`3I%0l3;$0}3B$0p3S$153B$1.3M$0X3`$0l3.$0c3l$
Ice Steppe Bull|(<W5&$<>6%$;p4d$<s6$$<64f$
Ice Steppe Rhino|(<U5#(<K5-'<94H&<n6)%<.51$<06#$;i4;$;{5$$<,4_$<[4W$<{55$;s4F$<_60$;u4g$;v5g$;}4q$<I63$=,5O$
Icebound Revenant|7;w5I);I5E&;o5U%;Y5C$
Icefist|F2s</$
Icefury|B9u=3$
Icehollow Behemoth|F.F)3$.w(x$/%)v$.S)-$.a)`$.l)<$
Icehorn|,01By$0/Cf$1EBv$
Icehowl|+?(;/$
Icemane Yeti|F:$49&9j4A&9l3{%9Z4K%:44'%:(4S$9K3v$9x3s$:'4&$9y4K$:65'$:84R$::4G$9q3l$9t4*$:E4W$:14[$9U3z$:<4a$:K4?$
Icemaw Bear|(;m2Y(;_2T&;v2f%;{2q%<$2Y%;f2k$<-2g$
Icemist Warrior|F2o>s-2c>q%
Iceshard Elemental|7.Z*Y%/a*c$/F+T$/}*n$/%*Q$/U+#$/N*c$/[*P$0A+x$/r*[$/t+k$.l*F$04+y$/o+^$/d+*$/i*O$/0*o$/i*x$00+k$.y*b$/V+^$0=+^$0#+c$/R+0$0(*z$
Iceshatter|G1[8B$
Iceskin Sentry|A8z=V(9M=>'8z=I%9F=J%8t=a$9^=B$
Icetip Crawler|(:f4-$:T4:$:V4-$
Icetouched Earthrager|75r50'664X&5z4W&655(&6@59%5S4e%6J5>%5r4z$5P5/$5Q4x$6%5$$6,4^$6=4w$625:$5H4o$5u5>$694m$5O4T$5r4M$6D5&$6-5/$
Icy Ghoul|A:_</+:v;j*:j;i):q;V(:s<)&:m;u%:{;z%:X<7$:i<5$:f;`$:i<($:v<5$
Image of Anub'rekhan|D2*6a$
Image of Kel'Thuzad|D2*6^$
Image of Noth|D2,6`$
Image of Patchwerk|D2(6Z$
Image of Razuvious|D2*6Y$
Imnek|F/*;0$
Imogen|F:?7r$
Impaled Valgarde Scout|F)[*P+)U*a%)i*P$
Imperial Eagle|(2l.u'1b.u'2'/%'0a/j'0a/Q&2<.p&0z/A&3A.a&1a/k&0y04&1V.x%2[-&%3*-5%290_%3D/)%3./%%0l/f$25.g$0i.k$1o0;$2#0k$1$.z$22-;$2h-+$2*0t$1e0.$2z.{$2/0P$3d/.$0X.}$2z-&$2'.q$2&.c$0v/w$1m.n$1H/Y$2y.n$3D.q$3).s$3w/$$29--$0}/h$1z0K$1i/`$14/9$1d0>$1/0=$2g-;$1a/T$0v//$
Imprisoned Beryl Sorcerer|F1VIB$
Improved Land Mine|U9<51&9#5#$9'53$9,5+$
Indu'le Fisherman|A/q<6%0-<W%0?<8$/f<=$0-<i$/{<l$/p<v$00<F$/q<g$
Indu'le Mystic|A05<m$02=%$
Indu'le Warrior|A02=)&0+<+%0?<d%06<{$/P<s$0?<@$0H<R$
Infected Grizzly Bear|(3p.y%4'..%48.I$3j.>$3r.0$3x.G$4?.=$47.+$4D.R$4&/($
Infected Kodo Beast|(/eK7'/[Jv$/nK$$/7K$$0*JA$/oK.$0$J}$/^K($/6KM$/oJT$/<K9$/KK@$/AKG$/aJi$/QK2$/}J`$/EK0$04JS$/vK8$
Infested Prisoner|U0,K+A
Infesting Jormungar|(<y46&==4($='4&$=z41$=a4<$=q4$$={4%$=P4:$=c4&$=43v$
Infinite Eradicator|.2i7A%307U%3&7G$
Infinite Timebreaker|.2n7;%
Initiate Gahark|F<EDG$
Initiate Greer|F1XID$
Initiate Knapp|F1XI;$
Initiate Park|F1SI@$
Initiate Roderick|F<CDF$
Initiate Vernon|F1XIE$
Injured Crusader|F8y8W)
Injured Defender|F)%*A)
Injured Drakkari Refugee|F4*.v-4'.<*3{.c'42.O&44.8%4?.e%
Injured Mammoth|(11:-%3x7p$1z:2$0s:4$3I8X$0g8Z$349H$
Injured Warsong Engineer|F.=K>$-mK8$
Injured Warsong Mage|F.tK$$-zK@$.cK5$.,KA$
Injured Warsong Shaman|F.#Ja$-pJa$
Injured Warsong Warrior|F.=Ja&.oK,%.WJi$.TK7$.wJi$.IK7$.cJh$
Innocuous Scarab|A?P;V(?Z;@'?e:z'?W;,&?+:f&?;;(&?Y:U&?>:P&?i:l&?8;>&?c:b%?W;g%?+:x%??;O%?L;l%?V;L$?5:_$?T:E$?J:F$>z:[$?A;7$
Inquisitor Caleras|F2/KV$
Inquisitor Salrand|F0tJ+$
Instructor Hroegar|F?<AI$
Iron Dwarf Assailant|F=T3b+>Z2'*=G3D)>&2/)>i5-'=;39'>^4''=W3R&=q2:&=P31&>81p&>f20&?>4Q&>.1z%>m4w%>V1o%>I5+%=F3V%>@2*%?04Z%=P3o$=;3J$=I36$>82#$=A3g$>i1v$?C4E$?*4l$>a1h$>-1g$?I4M$
Iron Dwarf Magus|F>m4}(>62#'>_4'&>H5)&?24U&=}2/&?%4h&??4I%>@1t%>521%>n5.$>61m$??4>$?B4V$?H4L$
Iron Dwarf Relic|U'i(0,'p(E+(,(A*'X(3((((-'($(H$'O(3$(5(<$(/()$'x(7$(W'i$'m's$(7'u$
Iron Rune Binder|F-E)$%.%(,$-7(/$-K(_$-C(0$,i(P$,g)O$
Iron Rune Destroyer|F*m'@**P'>)*t&{(*a&q'*_'B%*U&y%*M'+%*P'3$
Iron Rune Golem|7'w(I((+(6''p('&()(D%'b(7%(1(+$'U(%$'}(($'L()$'a(#$'g(F$(,'}$(6(3$
Iron Rune Guardian|F,j(P(-L(7'-=(+&,i)S&,W(v&.((0&-B(S&,l)H%-O(e%,n);%-C)&%,b(Y$-P(K$
Iron Rune Laborer|F*c'(.*X'4)*f'9%*m'-$*Y&w$
Iron Rune Overseer|F1N*$$12**$
Iron Rune Runemaster|F't(-*'k(E(($(=&'[(:&(-(0%(4(;$(8's$'P(-$
Iron Rune Sage|F*e&y)*j'='*U'+&*s'+%*K'($*L'8$*p&t$
Iron Rune Sentinel|7-2(g%->(P$-8(-$-Q'r$-`(V$-b(9$,e(T$-B(l$-E(@$-1(B$
Iron Rune Steelguard|F(@'w((3(E''n(S'(A(7&(@(-%(#(T%(D(G%'d(R$(-(O$
Iron Rune Stonecaller|F-Z(^%-:)3%-q(1%-,(8%-4(w%,r)O%-M'}%,z(?$-A's$-;('$.+(0$-M(I$,m(G$-I)$$-O(i$
Iron Rune Worker|F'z(>.'l(A''d(E''z(+&(5(&&(+(D%(*((%'N(3%('(8$(1(?$'[(:$(=(0$
Iron Rune-Shaper|F5D+?)5;+Y'5S+$&5C+M%5M+@$5Z*r$56+N$5G+&$
Iron Rune-Smith|F0^*(,1I*#'0w)9&19*7%0k*.$0m*M$0f)w$1Y*($16)j$1)*($
Iron Rune-Weaver|F38*8'3Q*e'4$+D'2V)a'
Iron Sentinel|=>:23'>e4f%=:3:%=@3m%>/2;$?B4/$={21$>o57$=T33$=;3J$>H3z$>`4F$?54h$>=47$?N43$>N5:$>@1v$=P3o$>-1v$=`3Q$>a1h$>f21$>j1x$=V3[$
Iron Thane Argrum|F5^*z$
Iron Thane Furyhammer|F0a*)$
Ironforge Champion|F?E;c$
Ironforge Valiant|F?R:X%?g;7$?7;+$??;;$?a;b$
Ironwool Mammoth|(9Y5'49_4f$8f6H$8e7#$8v7$$8E7'$8n44$8x6=$9M4l$8m6^$8d78$9<66$9)4I$8}4:$8Q73$
Iskaal Refugee|F)<0:))L00'
Island Shoveltusk|((P/%&)$/@&(`/a%)?/B%)E/Y%
Isuldof Iceheart|A'%*C$
Jadaar|F?g;9$
Jason Morris|F,r&l$
Jennifer Owings|F(T+g$
Jessica Morris|F,s&m$
Jessica Sellers|F7w:X$
Jimmy the Stable Boy|F-aGD$
Jin'Alai Medicine Man|F6w.l&7*.`&6y/#&7:.c%7..O%79.V$
Jin'Alai Warrior|F7E.`&7@.q&77.R%6z.a%70.q%7(.y%7&.R%7:.H$76/%$7,/.$6t/%$6{/0$
Johan|(46,T$
Johnny Yes|G<t>I$
Jormungar Tunneler|(4l;0$4s:c$4a:J$4_;)$4M:?$4T:{$4E:Q$4C:F$
Josie Birch|F7u:e$
Jotun|=2R9C$
Jotunheim Proto-Drake|)?KB^%>nC2%?^BM$>>C:$>yBL$=}CC$?GAq$?dB)$?=Bl$=OC1$>)CK$=oBb$>MC9$?;B:$=iCe$=hCN$?.Ak$?1Aw$
Jotunheim Rapid-Fire Harpoon|P?1B>->0C',>%C,&?5B3%
Jotunheim Sleep-Watcher|F<2C9%<BC2%;hCV%;qCG$<(C<$;pC^$<$CU$<1CG$
Jotunheim Warrior|F?9@o'?/@o&?4A/&=1Bt%;%D/%=7B>%>?B8%;1EH%?5@y$;OCu$;KE9$=CC0$;7Dq$:vDZ$;jD@$<EBk$;-CY$:pDG$>TBj$=PC#$:yDu$=rBr$:vDO$;GD2$;-D;$=HBc$:}CZ$>pAT$:{EI$=}Bf$>ZB#$>{AP$:wE:$>=BX$=QBq$=iBn$>GBc$<qBe$;*Co$:dD($<KBy$=ZBQ$;3E0$=FBm$
Julian Morris|F,r&m$
Junior Apothecary Schlemiel|F0G6Z$
Justicar Julia Celeste|G-[Gx$
K3 Bruiser|F8^5W+8a5L$8p5U$
K3 Perimeter Turret|U9<58&9*57%8y5/$
K3 Snow Runner|F9/4c$
Kaganishu|F3jGf$
Kamagua Spearman|F)Y09$)70H$)Z0F$)O0L$)K0=$)@0C$
Kamagua Turtle Rider|F)L01%)80>$
Karen "I Don't Caribou" the Culler|F/%GU$
Kaskala Craftsman|F1eHQ(1NHA&1kH?&1XHY%
Kaskala Defender|F/BFU(/hFP(/uEb(/%Ep'/.F&'/}Ew'0?F9&/AEj&/UFc%0>F#%/sFV$06F[$0<Ep$
Kaskala Shaman|F1gHP%1RH1$1EHA$1PH>$1ZHX$1lHE$
Kaw the Mammoth Destroyer|G2OH1$
Kaye Toogie|F7s:($
Keeper Witherleaf|F.(+D$
Kel'Thuzad|D./Jw$
Kevin Weaver|F6R12$
Keymaster Urmgrgl|F2cJQ$
Kili'ua|(.Y<5$
King Krush|*8TE`$5*Es$9gG_$
King Ping|*)Y/:$(j09$(1/c$'V.i$'@/+$
King Ymiron|I/C-Y$
Kirgaraak|G;23U$
Knight of the Ebon Blade|G8&>F(7q>l%
Kodian Conversation Credit|U0e+L$
Kolramas Slime|U5T.S&5Z.I$
Kor'kron Battle Wyvern|(51<H'5b;o$5>;q$4x<?$5L<)$
Kor'kron Infantry|F<W=b2
Kor'kron Pillager|G4n<B(5F<.'
Kor'kron Reaver|G7r9y'
Kor'kron Riding Wolf|(5F;{,
Kor'kron Vanguard|G4v<>+5E<.)51<.(58;{%5><C%5)<B%4q;i%55<J$5(;{$4i<F$59<6$
Kor'kron War Rider|(28=#'
Kor'kron Windrager|G29<z&2.<y$
Korf|A'&*F$
Koro the Wanderer|F2<+h$
Kreug Oathbreaker|B1O4S$
Kul the Reckless|F?==7$
Kul'galar Oracle|F:_CJ(:VC=%
Kutube'sa|F7'.g$
Kvaldir Berserker|FBF;@&B(;x&BS;8%B6<*$
Kvaldir Deepcaller|FBP;e,BD;_&
Kvaldir Harpooner|FB6<''BR;6&B';z%BF;A$
Kvaldir Mist Binder|FCx;5'C`;d&DG:h&Dm;8%Cu:y%D?:T%D';/$Ce;W$Cl;5$D_;'$C^;A$Dt;+$Dd:i$D4;z$Du:n$DQ:W$Cu<)$Cb:M$D8:w$Cq;J$D::j$CL;v$
Kvaldir Raider|F0%FD&03F<&07F-%/PFZ%/rFL%/xF:$/wF%$
Kvaldir Reaver|FC`<'(D$<$'DV:a'D-:z'CS;T'DU:t&DB:m&DJ:W%D/:b%Cf;y$D+;,$CR<#$Cm<'$D+:n$Cj;O$Dp:h$Dk;($D@:[$CM;k$Ca:C$C^;q$Cj;=$Ca:R$CX;E$
Lak'tuk|)21<m$
Lalla Brightweave|F7}:d$
Landing Crawler|(,FI4%/#Kd%,@IQ%.6KM$/3Kf$.BKL$.oKl$,_HZ$/0Ko$,PH}$/*Kx$/'KY$.PKN$.xL'$
Large Spotlight|U?F;e$
Large Vrykul Harpoon Gun|U)T)G$
Lead Cannoneer Zierhut|F.q75$
Lebronski|F(^'i$
Leprous Servant|A1K5?)1<5G'
Lessien|F5w2?$
Librarian Andersen|F1[IB$
Librarian Belleford|G7W;P$
Librarian Erickson|F1ZI<$
Librarian Hamilton|F1MIQ$
Librarian Jeffers|F1WIC$
Library Guardian|P>k6='>G6)'>I68&>q5H&>u5p%>a5i%>E5I%>n6O%>a6+%>U6P%>T5l%>Q6-$>k62$>h5a$>n5h$>U5Q$>S5[$>t5<$>c6V$>r6$$>f5w$>R5F$>v5V$
Lich-Lord Chillwinter|A3dEK$
Liere Morningsong|F?W;'$
Lieutenant Celeyne|F+2&@$
Lieutenant Ta'zinni|F/B=k$
Lifeblood Elemental|77CC0'7'CY%6vCC%7*C-$7*C8$7ACV$7@Bz$76C&$7PCn$6eD&$74C2$7'CN$7HCG$
Light's Breach Defender|G5m2@(6'2H&5u2L%5{29$
Lightning Sentry|71K)l&12*D%1K*=%0y*^%1`*4%1W*E%1r*2%19)Y$1B*K$1d)}$1G)_$0j*Z$0u*I$1L*P$0{*>$1f)l$1B)N$1W*.$0s){$1^)r$1#*T$14*T$1.)m$
Linna Bruder|F7x:h$
Lion Seal|('R':*'i&{)'K'A&'X''&'i'0%'A'H%(*'&%'k'>%'y'7%'U'0$'_';$'q',$
Lion Seal Whelp|('g'&/'P'<-'n&w('D'D'($&r''Z'<&'Y',&'w'%%'U&y%'k'1$'?'J$'y'4$(,&{$
Lisa Philbrook|F0z0h$
Lissan White|F+;/-$
Lithe Stalker|A9L>0&9r=Y&9l=l%9r=G%9.>+%9O=s$9g=@$9=>/$8y=v$:#=n$9A=u$
Living Lasher|74*Cv'4,D5&41D'%3nCk%43DH%3xDH%3sD:%3yCf$3qD$$4'DB$
Logistics Officer Brighton|F(k*D$
Logistics Officer Silverstone|F-wGN$
Loguhn|F0m;P$
Loken|V?W6x$
Longhoof Grazer|(3`+,'2A)x&3()f&3<*[&36*t%3H*c%3e+<$3%)}$2'*-$31+:$3$*,$37*$$2u*3$1y)x$1Y)$$1Y).$2e*'$3K*o$2J*1$2p*+$2X*2$36+%$3<+5$3x+5$2:*,$
Longneck Grazer|(5#H`%6@Hh%68IS%6iIA%6OIX%6fIU%6YI`$5+F}$6*I*$6jI%$4lFw$5OH{$4{Fa$6>I+$4nG+$6+ID$5>Gi$4rFi$4sFU$4eG4$5'Hp$6ZI-$6>HP$4jFJ$6BHF$4dGG$5%HH$5zI8$4mGP$6EHW$
Longrunner Taima|G0xD:$
Longtusk Fisherman|F)c0N&)F0@&)W0@%)=0R$)/0S$
Loot Crazed Diver|F0?H[*0<HN'0KH>'0GHN$/{HD$
Loot Crazed Hunter|F0_HQ&0=Hw&0cHl%0THh$0aH_$
Loot Crazed Poacher|F/OGN%/BGs%/NGa%0&Gf%/YGU$/`Gb$/sGX$/tGk$/vGN$01GK$/0Gu$/fGm$/0Gg$/9G9$
Loque'nahak|*8&HY$6%CI$58E{$:4E*$63IS$5KD'$9TGf$6NHH$
Lord Everblaze|75r8D$
Lost Drakkari Spirit|A7A1?&7@1S&7D1k%781>$5005$590O$500@$791b$7@1x$5;0)$7-1f$5$/t$4v/k$
Lost Shandaral Spirit|A7[9/,6c9d&6r9n%779E%7f9#$7C98$6W8y$
Lothalor Ancient|8/<=U$0>=C$02=h$0M=d$0A>%$/o=o$/N>'$/T=E$
Lucid Test Subject|A1y=,$
Lucky Wilhelm|F6}Hw$
Lumbering Atrocity|A96>-'9C>/'9r=>%9G=X%9#>*%9R=c%9-=V%9k>-$9X=w$9m=`$8[>($9m=Q$
Lurid|F0[C($
Lurking Basilisk|(7?1$%6h0r$6w0?$7a0O$7.0?$7o1'$6G0B$7r0d$7?0q$7b0`$7M1($6u/x$6V0o$7=0M$7U0o$7b1($7o0s$7<0$$6}0r$8,0c$8(0R$7-0N$6<0M$7@0<$71/u$7+/g$7M0b$8/04$7a0r$7J0o$731($6f0+$
Luthion the Vile|G2$BR$
Maddened Frosthorn|(/$/O%/3/X%/5/C%/B/N%.y/C%/y/P%/{/[$.j/M$06/K$/j/R$/^/V$/*/F$06/U$.b/S$
Maevin Farmoon|F40,Q$
Magic-bound Ancient|71BLh$1uL&$1}K7$2LKp$2MKP$1^LA$2dLw$2kL8$
Magister Arlan|F8.:&$
Magister Brasael|F8.:%$
Magister Keldonus|G0=?R$
Magister Sarien|F8-:&$
Magistrix Iruvia|F?H:^$
Magistrix Lambriesse|F8/:&$
Magistrix Vesara|F8/:'$
Magmawyrm|B3R<o$3_=o$
Magmoth Crusher|F4#Fo%3TH2$3iG8$3mH#$3lG^$3}GT$3eH*$4(Gm$
Magmoth Forager|F3oGR&3iGx&3PGm&3XH)%3{G6%3zH&%3XGs$3HG`$4#G_$46GI$41G($3XGF$3sGC$3pG2$45G8$
Magmoth Shaman|F4&Gu,3uGb*43Gc)3yGB(3OG{'3{Fv&4CH%&3oG2&3^H*%3[H;%3vH2%45H1%3^GU%3xGo$3GGr$3oGE$3TG^$46G5$3nH'$4.G%$
Magmothregar|F3qGn$
Magnataur Alpha|F359G$218p$3L8X$2y8o$0d8b$3x7o$0z::$1z:5$
Magnataur Huntress|G.OI0%.oI6%.}Ht%.YIN%.jIK$.NI?$/:Hv$/THt$.aI$$
Magnataur Patriarch|F2'8Z%1(9v%3W8%%1c:%$1f:1$2a9y$2h8P$2a8J$2e9m$
Magnataur Youngling|F2g9p%3U8#%1f:,%2e8K%1'9u%2)8[%
Maiden of Winter's Breath Lake|F-q-D$
Malas the Corrupter|B5`.7$
Male Frost Leopard|(7U.C$
Male Icepaw Bear|(7R.D$
Malefic Necromancer|A:';i%:0</%:O;y$:S;V$:M;M$9y<%$9t;j$:T<3$:7;n$9h<'$9t;H$
Malithus Brightblade|I?A:T$
Maloric|F6`9e$
Mam'toth Disciple|F9',4)9$,a'8t,4&8i,<%8{,R%97,K%97,t%8i,c%8y,@$8y,p$8n,F$9K,M$9@,6$9G,d$98,b$93,.$
Mammoth Calf|(2&Hj)0_GU(1LG<(1yGA'3xFH'0lH-'2(HE&0dGn&3^FT&1CG[&26Go&3%I1&1lGq&1kGJ&1(H,&2{H,&38IQ&3WFE&2lHF&0_H+%3qFQ%1qG7%1nH1%10Ga%1QGe%15GB%1CG@$1}H#$
Mangal Crocolisk|(6sFr%6kHd%7xFJ$64G1$6?F+$7&I6$7/Gc$65Ej$6;FO$6{H.$70Fp$78Fj$7(GO$6rIV$6wIC$6GFi$7JG<$5vF1$7AG'$7SGI$5kF)$7,Gm$79G:$7FG1$6=F^$6<Ey$6-FI$7BFY$73FZ$5uF#$6aHT$6NFq$6pG6$6%F)$7GFj$6rHy$7JG$$7RFl$6zIP$5wEr$
Mangled|A>x@V$
Marge|F233%$
Marrod Silvertongue|<.8*.$
Marsh Caribou|(/$GU(/zG['1uD#&10D#&0zD#&1nCs&0kD=&1(Cu&2$D+&0&G;&0zCl%0_F.%0eCq%0tEg%/XG*%1AD3%1eD3%0SFb%0uF/%1lD+%1:Ct%0KFs%/WGQ%0dEM%0FE)%1vD4%0jD,%/sGn%1@D#%0LF6%0:Dq%0RD#%1:D;%0QE5%1cDE%/VFk%0,D}%/wGP$03GM$0NEn$/IFg$0oFS$0wEr$0XEA$/oG.$/4G'$0'E7$08Gl$/QGc$.jG$$/{Ff$0KFK$0GFC$0FG&$/gFn$.uG2$0cEn$08Fz$/mGE$.iFf$
Marsh Fawn|(/ZGQ)/}GZ(/wGO'0/Gh'/qGo&/}G>&/cG`%/NG`%/:Gz%03GM%/nGE%/fGl$/1Gt$
Master Summoner Zarod|A9[A@$
Mate of Magmothregar|F4'G{&3wH*$3{Gf$
Maz'dinah|I?B:U$
Meatpie|F7nGo$
Mechagnome Attendant|P>t7''
Mechagnome Laborer|P<'7D&<*7.&=X4h%<%6b$=f4T$=c4E$
Mechano-hog|P8(:`$
Megalith|=.w)*$
Megan Owings|F(R+a$
Mei Francis|F7n:6$
Melador Valestrider|:?T:T$
Melee Target|U?c;1&?_;Q&?,;&$?`;f$
Meline Duskpath|F?U;'$
Mendez Nightshadow|F7l:c$
Micah Stonebreaker|A(G+R$
Mindless Ghoul|A1[5*>1g5A<
Mindless Wight|A2%5[%1v59$1d5P$1{5B$1l5U$2/5e$2*5F$1o5H$1y5L$
Minion of Kaw|F2GH1+2UH8%2WH)%2ZH0$
Mirador|(9J9o$
Mistress of the Coldwind|G5m;Z$
Mistwhisper Oracle|F9-Fh'8gFf'8wFl'8hG.&8{FK$8qFN$8xFX$9&Fz$
Mistwhisper Warrior|F97Fj&8hG'&8wFZ%9&F`%8eFo%8PFb%91FP%8ZFv$8JFq$8{Fs$8AFm$8FF}$9'FK$9,G*$8kFS$8^F_$8jG<$9%G$$9)G@$9.Fr$
Mjordin Combatant|F?3AF/?<AK(?1AV%
Mjordin Water Magus|F=?Br%=<BQ%>ABS$;zDW$>VBr$<sB^$>kBc$:wD[$<iC+$;{DM$<qBM$=AB?$=2B@$=bBQ$=UBJ$:pDI$;XCw$;;DM$<[C#$=iBt$=sBg$;XCe$
Moa'ki Bottom Thresher|(.w:o$.X;-$.j:w$/#;J$.h;6$
Moa'ki Fisherman|F.y;8'.y;($/*:z$
Moa'ki Turtle Rider|F/D;*&/;;/$
Moa'ki Warrior|F/#;1+/X;)(/<;?'/4;2%/1;G$/F;2$/-;)$/O:f$/P:s$/O;/$
Molly|((w0_$
Mona Everspring|F8):b$
Monstrous Wight|A6`DV$7rC?$6VCr$8JD4$7FDH$8,CH$7UCS$6hBx$
Montegue Krole|G4?5Q$
Moon Priestess Nici|F7}:a$
Moonrest Highborne|A1,?L&0i?H&0[>w%10>N%0p>x%1B>}%0w?8%1C?1%1A?B%0^?,$0`>a$0j?2$0r>a$0o>P$0j>k$0`?9$0h>W$
Moonrest Stalker|21E?[&1K@#&1=@0%1D?k%1A?J%0*?.%0l?J$0O?h$07>V$07?3$0S?^$0X@*$/q>O$16?c$1>?y$1&@E$0K?O$0G??$15?U$0E>f$0E?[$/}>g$/y?+$1$?p$0G?,$09>t$01?=$/w>Z$1$?f$/n>d$/q>t$0}?E$0a?t$0J>Y$0P?y$0<>K$0E>x$0b?I$
Morbidus|B:eBi$
Morgom|F213%$
Moria|(2UH/$
Mossy Rampager|76r04$7%/o$7V0Y$7U0p$7-0x$7f0l$7:0L$7@0b$7n0P$
Mr. Floppy|(3S.+$
Mulch|A6'4l$
Mur'ghoul Corrupter|A-x0j%-10t%,N0n%-U1*$-:0h$,v0f$
Mur'ghoul Flesheater|A-30x&.#0l%-`0q$-^0c$,J0k$,f0u$-P1%$
Mystic Tomkin|F/oD:$
Mystical Webbing|U2$B=%
Nargut|(8#:&$
Narrhok Steelbreaker|I?A:U$
Nascent Val'kyr|A<+9'&;{8`&;h8T&<%8:&<88O&<08a%<'90$<H8z$<-8L$<49,$<79?$;`8E$<+8r$<=95$;e8:$;u8N$
Naxxanar Skeletal Mage|A2#Bk'1nBl%1lB`%1cBj$
Naxxramas Dreadguard|A1Z5C&1N5+&1T51$
Naxxramas Necrolord|F1v4V$1a5)$
Naxxramas Shade|A1M5-.1Z5D%
Necro Overlord Mezhen|F.Y-y$
Necrolord|F.[-{//8.D(/B-Z&.5.<&//.S%.p.Z%/<.=$/#.v$.X.C$.{.k$
Necrolord Amarion|F1R6D$
Necrolord Horus|F1M5*$
Necrolord X'avius|F1a5K$
Necrotech|F-Q0r&,S0d%-=0w%.-0g%-m0`%,m0o$
Necrotic Webspinner|(9/>P$8@>:$:(@($:5?D$8R>B$:B?>$:%?m$
Needlemeyer|F(['g$
Nerub'ar Corpse Harvester|A.SJ4$.jJA$/;JM$/eJ'$/$Ia$.lJ6$
Nerub'ar Invader|A.lJJ'/5JT&.bIh&.HIw%/)JX$.dJ@$/mJ7$.tIF$/^JR$/mIr$/RJO$/ZJD$/eJK$.<I{$.bIV$/gJB$/uJ)$
Nerub'ar Scarab|A1CEG'1`ES'1-Ei%
Nerub'ar Skitterer|A/_J-'.ZJ,'/6JH'.lJ(&.rJ@&/VJB&.oIz%/FJD%/gJ$$.KJ&$/$JM$/NJ8$.aIo$8aJ$$/NJ,$/VIx$/(J?$
Nerub'ar Tunneler|A1VF/&1VET&18F#&18EH%1tF,%1cEW$1cF-$2'Eo$1,ED$1?Em$1+Ee$1cEN$2%Ee$1_F#$1rEm$1*F'$1KEq$
Nerub'ar Venomspitter|A1dEh'1@Ed&1.Ew%1bFE$1QEc$19Ek$1<F%$1OEE$12E=$1KF,$1eEu$1mF+$1REs$1uE}$1}Es$1(EW$1xEe$1ZF;$1GEM$1KEX$1@EA$
Nerub'ar Victim|U.pJ3(/KJ?(/TJ+'.fIy'.lJ?&.yJF&/fJ(&.gIg&.{Id&.sJ&%/RJK%/^J>%.tIy$/;JQ$.ZIm$/+J?$.XJ3$.TIx$
Nerub'ar Warrior|A1oF%$1aFD$1IEP$1pEi$1[Ez$1/Ee$1XE[$1NF8$1?EQ$1&EH$1REH$
Nerub'ar Web Lord|A/XIu$.II{$.eJJ$/(JN$/7JO$.YIf$/vIp$.dIS$
Nerubian Cocoon|U6S/*'6E/=%67/&%6S/9%6O.{$6g/L$6k/5$6o/?$6c/.$
Nesingwary Game Warden|F7-Ht(74I+'7#Hx%6oI)$
Nesingwary Trapper|F/mGK$/cGN$/YG[$/oGg$02GP$/UGG$0)GX$0(Gh$0$GL$/RGS$/dGf$04Gb$/wGU$/iGZ$/yGc$
New Agamand Deathguard|G(A+l'(K+7&(`+U%(5+d$(P+l$(^+h$(Z+@$(7+O$(:+X$(I+U$
Nexus Drake Hatchling|-3.LT$25MF$35M)$1`MJ$2fLx$1rML$2wL+$
Nexus Guardian|.0P@'$1D=Y$1R=9$
Nexus Watcher|.2MKr&3'LV%2fLx$2$MM$1nKm$1eLl$3,La$1wK<$
Nicole Morris|F,q&m$
Nikita|2,r&m$
Ninsianna|F7Y:I$
Nixi Fireclaw|F7n:I$
Njorndar Spear-Sister|F=4C*'>[BA'<^C)&:lD%%>bBi%=GBE%>EB:%>rB/%;@ED%>7BF%:qCd%=*BE%>iBK$;rDJ$<}Bu$;1DU$=aBI$=?Bi$<OC'$>ZB}$<uBl$;FCu$;XCn$=XC$$>nAs$;WD*$:vE;$=LBR$;<DM$:wCr$<[Bn$=KC$$=WBe$=MC.$;{DN$;'E6$=<C7$><Br$;PE2$;<E*$;CE5$>MBh$;jD>$=WC2$>CB[$;,Dr$=MC9$>rBs$=:BT$;6EO$>kB@$
Noozle Whizzlestick|I?T:T$
North Fleet Marine|F+e&9/+{&.-+b%y&+n&6$
North Fleet Marksman|F+b'$%+1&U$+Q&}$+F&a$+J&k$+g&n$
North Fleet Medic|F+3&H&+X&b%
North Fleet Reservist|F)I%44(v%)/(}%D/)m%E-)X%v,)J%Q+)p%i*)5%b%
North Fleet Sailor|F+e&l)+q&v(+Q&z'+d'0&+z',&+I&U%+9&V%+S&[$+t'@$
North Fleet Salvager|F,'&f*
North Fleet Soldier|F+[&z(+j&o%+H&o%+N&X%+9&d%+Q'($+;&T$+l&}$
North Sea Kraken|VBR;B$BB;3$B*<+$
North Sea Kraken Bunny|UAY;b$
North Sea Shark|(@t:p&A*<.&
Northrend Homesteader|F.6*,0
Northsea Duelist|F&v.@$
Northsea Mercenary|F.oG7'.5Fy&.BG)&._G+&/'G=%.MFz%.rGB$.zG3$
Northsea Thug|F.pG4%.ZG-%.QFz$.IG($.sGC$
Norvin Alderman|F7d:R$
Nozdormu|02x7G$
Off-duty Battleguard|F/5J'&
Offspring of Magmothregar|F4*Gg-3}G}(4-GZ$4/G{$
Oil Pool|U2NG3'1uFp&1bFh&1YF{%20GC%2+G$%1IF{$2CGO$29G2$2LGE$2UG`$2OGW$1/FM$25G'$1DFn$29GS$2CG+$2=GG$1uG#$2WGO$2gFB$
Oil Slick|U:X=u%;5>k$
Oil-covered Hawk|U2IG)&2XG3%2JG4%26F{%1fFl$2(Fs$1QFl$2MGO$2-G.$2>GW$2>GA$1ZFa$2.Fh$
Oil-soaked Caribou|(2FGG%2DGV%22GB$1QFf$2XGT$22Fp$1cFi$2%G-$24G.$
Oil-stained Wolf|(1xFy'1MFz'0sG5&10FV&0iG7%2TG/%0nFt%0jG&$19Fv$2+Fw$1nFv$2)Ff$28GU$11FL$1FFS$1%Fw$2*G.$2DG,$1@Fo$10Fn$1)G/$1>Fd$26G&$1CG'$0bFw$24Fh$
Oiled Fledgeling|(2RG4.2HG*-27F}*1gFl'2-G.'1PFk'2NGO'2'Fs'2=GW'1^Fc'2.Fh'2=GA&2EG2%
Old Crystalbark|91BLy$2XK;$2&MG$1qKp$
Onslaught Bloodhound|(3(4v'3B5)$3#5H$2e5-$2[4o$2r5>$3>5B$3559$2e5B$
Onslaught Commander Iustus|G3(4z$
Onslaught Darkweaver|G<PF5-<MF(&<UFV%<FF@$
Onslaught Death Knight|F4Y7f%4R7;$4_7K$4K7$$496k$4L7H$4P7P$4>7>$4776$4n7e$4H78$4e7n$
Onslaught Deckhand|F.<7K4.F7U&.O7K&.K7W$.J7>$.K7c$
Onslaught Destrier|(<VFM(
Onslaught Executioner|F/J7N$
Onslaught Footman|F/87X*/M7l).z8&(/^7=(/C7<(/&7q'/(85'/^7N&/y7:&/=7N%/O76%/M7G%/S7`%/Y7/%.v7V%/:80%/-7^$/(8B$/778$/C7t$/F7`$.[78$/#7L$.I7g$.r89$/Z7q$.Y7o$/97o$/E8.$/l7H$/*79$
Onslaught Gryphon Rider|F<gFR(<qG&(<fF_'=(Ev'=.Eb'=?FW'<^F*%=%FO%=@F,%<iF*$=2En$=&G1$=^FM$=^FA$=WG)$=BFF$<kF5$<}F>$=*Fv$=7F+$=RF^$<uFV$=AG1$=-FE$<IF.$=^F6$=KF9$<qFe$<sFJ$<WFX$<sF=$<xF3$<aFC$<eEt$=,F2$=,F`$
Onslaught Harbor Guard|F<eFD1=.G',<OFA*=0Fl*=7FE(=JFo(<YF5'<pF<&<oFK&=$FB&=XF[&<HFC%=RG$%=dFi%=eF<%=KFF%=cFI%=BF1%=JFb$=fFY$<{FM$=LG'$<vF-$=VFF$<tFY$<qG'$<pEn$=FG/$=5F%$<jF}$<kFe$
Onslaught Infantry|F2f5N)4e7a'4@6z&2Z5'&4+6u&2d4r&315F&3(4}%4O7*%4[7C%2[5V$497.$4H76$4>79$375-$4I7?$3156$2{55$375=$3C4{$2c5=$
Onslaught Mason|F3&4x)497*(2h5Q(395D'4T7F&4E7$%2i5G$4J71$2_5I$2`4r$4`7S$4:6y$3=55$
Onslaught Paladin|F=QFE%=?Fd%<aFC%<OFB%=8FP$=TF6$=6Fv$=jFM$<oFT$=JG#$<VFN$=TFs$
Onslaught Raven Archon|F4R7C$4K75$4a7V$486v$4A7&$
Onslaught Raven Bishop|F<QFF)<dFC&=DFx%=8Fa%=cFV%<hF=$=fFG$=JFG$=-FF$=NG1$<`F5$=KF0$=NFn$=6Fw$=VFe$
Onslaught Raven Priest|F/@7?)/476%/E74$/;7L$//7c$/%8($/77Y$.d7B$.v7W$/?7_$
Onslaught Scout|F3K5A%2d5:$2r4f$3.5Y$2y5T$2Z5N$3K5($325L$3N4l$2U4l$395V$
Onslaught Warhorse|(0/7$&.E7h$/M7O$/*80$.L7F$.z6}$/f7E$.M78$.l84$.t8*$.s7i$/@8*$/>7p$.Y7h$.X7y$.z7;$/87J$
Onslaught Workman|F/48#*/X7[%
Orbaz Bloodbane|B7m>B$
Orca|(&b-z''n.h$)l&}$).0v$'f0k$&,.g$'7/V$&O-'$(j0e$)i'.$
Ore Cart|U/6GV$
Orgrim's Hammer Scout|F;(@V&;:@e%<)?o%;:@T%<)@o$;m@5$;R?c$;A@/$;+@G$;y?Y$;$?s$<*@*$:z@4$;6@@$<,?a$;#@A$;+@o$;B?d$;&@'$
Orgrimmar Champion|F?C;e$
Orgrimmar Valiant|F?C:X%?f;>$?j;.$?`;b$?D;@$?/:}$?7;+$
Oric the Baleful|F+c(g$
Overlook Sentry|87TAs$
Overlord Drakuru|B8l2q$
Overseer Deathgaze|B5)4[$
Overseer Faedris|F<M>K$
Overseer Jhaeqon|F>2>>$
Overseer Savryn|F>A?9$
Overseer Syra|F:`4b$
Overseer Veraj|F>V>N$
Overworked Nag|F2*3(%263%$
Patricia Egan|F7{:X$
Perch Guardian|78vHv(8cHe'
Perobas the Bloodthirster|H.+(o$-h*1$.o+N$
Pit-Fighting Spectator|F0G2$.0V1y%0N1s$
Pitch|(5WF%$
Plague Eruptor|B4a<N$4s<Z$5#<v$4Z<_$
Plague Sprayer|V5v.U%52.Q%5F//$5f.a$5<.f$5W.s$5K.R$58/7$5-.l$5..x$5,/6$5T.^$5L.{$5G.e$
Plague Wagon|U1z4e%1j5#%1^5Y$1}5D$1e4o$1w5U$1W4_$1i4T$1Z4z$1Y5M$1s5/$1{5e$1V5@$2.5V$2+4r$1l4e$1k5S$1T4k$1I4y$1s59$1P5*$1G4j$1{4y$
Plagued Dragonflayer Handler|F)P+x%*2,'$*-,5$)f,,$)g+{$
Plagued Dragonflayer Rune-Caster|F)U,.$)i,#$){+w$
Plagued Dragonflayer Tribesman|F*.+t'*),3')d+{')n,.'*3,0%)_+n$*(,&$)S,#$)w+n$
Plagued Fiend|A:_=:%
Plagued Magnataur|F2%C^&2@D6&2?DN%2KCo%2>Cu%2>CT$3(D=$3HE.$3IDp$3BDX$2OD@$34DS$2qDw$3.E1$2rDW$2WD4$2UDN$
Plagued Proto-Dragon|-)`+{$
Plagued Scavenger|A.NGm(.bGt&.AGd%.sGp%.TGy$.`GK$.JH#$.PG[$
Plagueroach|A5s4*15n44$
Plains Mammoth|(>F0y%>P0i$>W1L$=z04$>211$=o0>$>10n$>*0J$>J0Y$>-0d$
Player Mirror Bunny|U9^>F$
Practice Dummy|P4`=+&
Presence of the Old God|U=l@k$
Priest Grimmin|F?M;&$
Priest of Rhunok|F8F/8&8`/+&8H/(%8e/>%8N/E%98.s%9T/>%97/f%9e/=%9c.j%8S/&$9l.u$9f/#$9;/?$9R/J$9k/d$9x/W$9g/W$9^/o$9R/1$9R/$$9T/V$9^/d$9_.u$9j/o$
Priest of Sseratus|F9:0n%9(0u%8y1s%9%1A$8s1:$9@1M$8o0f$8o0s$9_1/$8t0{$8p1H$8p1k$8}1e$9K1M$
Priestess Alorah|F?I;&$
Primordial Drake|-9SF3':%F5%9}FZ%9OFP$9YFk$9nFG$9GF>$9pF1$9RF_$9[FD$
Primordial Drake Egg|U:+FC%9HF_%9WF.$9`FE$:*F1$9xF7$:7F?$9XFe$9cF7$9bFT$9{FE$
Prince Valanar|G2&Bn$
Private Furlbrow|F47,b$
Private Jansen|F46,a$
Private Molsen|F45,Z$
Prophet of Har'koa|F6B.B$
Prophet of Quetz'lun|G7O,,$
Prophet of Rhunok|F8S/6$
Prophet of Sseratus|G9%10$
Prospector Gann|F1H*&$
Prospector Torgan|F1-*'$
Prospector Varana|F0q*+$
Proto-Drake|-*O-^%*,-w%*W.9$*X.%$
Proto-Drake Egg|U*<.*.*P-a,*P-w(*;-g(*N.-&*.-C&*,..%*=-q%*Y.1%)v-Z%*--_%*<.3$){-A$*&-i$*:-T$*G.8$*B-M$)s-G$*g.<$
Proto-Whelp|-*M.3%*?-w$*^-M$*Z-Z$*9.7$*m.F$*Y.)$*f-h$*H.'$*e-u$*7.'$*H-q$*e.,$*P-z$)z-w$*J-H$*l.4$)z.0$*Q-e$*Z-n$*/-w$*1./$*A..$*(.6$*'.%$*7-m$
Pustulent Colossus|B:4?{$:F?K$
Pustulent Horror|B9H;Q%9*;q%;?<g$9>;f$:u<A$9G;=$:T<A$;'<V$9U;*$95;_$;+;:$
Putrid Abomination|A5I4@'6J4D%6P3r%654)$5Z3O$6%4C$5K3m$564A$5E3}$6#3Y$5h3P$6'3}$623n$5M38$5O3L$6G3z$5z3O$5_40$5e3e$5o4;$6T3d$5o3=$5V3{$
Putrid Wight|A.n.u$.o-x$/2.@$.C.K$
Putridus the Ancient|><r<j$=K>U$:D?g$;<<)$;b<5$
Queen Angerboda|F/D-X$
Quetz'lun|X7O,3$
Rabid Brown Bear|('1.[&&t.p%'3.M%'G.b%'?.k$'M/)$'%.n$&o.z$&e.s$'@/)$'D.w$'E/7$
Rabid Grizzly|(2-=w'1o>0%0a4N$4;5%$1^>T$4m5a$1y>&$2<=o$1o>N$1r4?$1_>f$0r4C$4e5@$1_>D$1#4h$4n5J$1q>X$2/4A$1j?&$0o4T$415?$1Y>s$4;53$
Rageclaw Berserker|F5S23)5&2-$
Rageclaw Hunter|F5S24(5%2-$
Rageclaw Primalist|F5T27(
Rageclaw Pup|F5t2F(
Ragemane|)5)1G$
Raging Boiler|73YIE$3fI>$
Raging Flame|73I=b(3<=o'3m=V'3K=r%3c=f%3U=f$3A>$$3S=S$3t=j$
Ragnar Drakkarlund|F+OGx$
Rainspeaker Oracle|G7JET%7;EY%
Rainspeaker Warrior|G7IEd&7GEM%76EX%70Em$
Rakat|G65E>$
Rampaging Earth Elemental|7($(5''P'm&'i(D&(.(&%'['b%'w(.$'{(A$'j(($(7's$'O'y$'j(3$(,(C$'l'o$'Y(9$
Rampaging Geist|A6[1R'6U1b%6w1_%6r2a$6v1s$6g1[$6p1O$
Ranged Target|U?g;&(?Y;T$?_;c$?e;Y$?);$$
Rattlebore|)54:n$
Ravaged Cavedweller Worg|U=W4<$=84'$=b45$='4$$=43s$
Ravaged Ghoul|A:u?v):q?P':o@S';(?o%:m@i%;.?_%:l@/$;*@7$;,@O$;<@<$:s@`$
Ravenous Jaws|(<SG%$==F6$=DFI$<:E[$<iEG$=(F=$<nE[$<fFn$=eFr$<YE8$<JEm$<REO$=$F{$=*Ea$=2G5$=pFf$<vF_$=&E}$
Ravenous Jormungar|(;t2[(;f2j';_2S'<'2d&<*2n%;v2q$
Reanimated Crusader|A9p:*(:?9p&:L:*%:%:>%:/9a%9V:@%:':%%:?9a$:C9}$:3:9$:29}$:B9V$:29Q$9s:F$9z:Q$:/9k$:5:+$9^:4$:,9t$:/:E$:?:-$:*:R$9i:M$9y9e$9x9t$9j:A$:O9b$
Reanimated Drakkari Tribesman|A454h&4,4g$4<4c$3m4h$464T$4E4Q$
Reanimated Frost Wyrm|B4W;&$2K:1$2Y9q$3_:e$2u:K$32:H$2_:#$29:X$2l:X$
Reanimated Miner|A84?J)8Y?c(8G?_'89?=%8b?m%8@?O%89?g$8.?T$8%?U$80?d$8l?Y$
Reanimated Noble|A1N6C)
Reckless Scavenger|A.NGT$.GGE$
Reconstructed Frost Wyrm|B1v5@$1?52$1^4W$
Reconstructed Wyrm|B4U;l$
Recruitment Officer Carven|G-kGM$
Red Guardian Drake|-1hJ,%1eI3$
Red-Eyed Ben|F&s.T$
Redfang Elder|F30-E&2w-N$1W+R$2>-x$1-+R$
Redfang Hunter|F2j-B&3&-t%0p+N%1$+s%1C+j%1N+l%1Y+Q%35-n%30-0%3(-6$2@-w$2f-}$2n-k$2z./$2E-@$2Z-c$14+_$2J-p$32-Q$
Reed's Steam Tank|F7#3?$
Reef Bull|('X/))'R/:%
Reef Cow|('z/2''u/Q&'s/=$
Refurbished Shredder|P/B2J$/32S$/H3L$/I2s$
Restless Lookout|A=W@h(<wA^&=w@W%=?A&%>4@z%=b@z%=sA)%=,AX%=Q@s$>,@_$=#AJ$=5AV$>(@x$=AA<$=SA9$=H@n$=V@Z$=6AH$=6A8$=bA<$=i@W$=s@t$>1@l$
Rhukah|(7}:&$
Rhunok|V9k/=$
Rhunok's Tormentor|F9_/?$
Rhydian|G9L9k$
Riding Horse|(/*8,'
Rig Hauler AC-9|P3-Gm$
Risen Alliance Soldier|A:o;y5:g<1):s;_':z;}&:z;m&:q<-%:p;m%:t;V$:r<3$;%;i$:_<6$9w;j$9s;H$:2<1$:);l$9v;z$
Risen Crypt Lord|A.<Go$-CH^$.5H+$-MH<$-^H($
Risen Gryphon|A1Y5u$1W6;$
Risen Laborer|A<tAS9=o@X/=Y@j+<xAK)=uA7(==A9'>0A('=OA:'=YA,'=3A?&=eA@&=&A`&=2Ab&>*@d&=<A*%=oA'%=c@v%=wAC%=?@z%>$@t%=4AO%=d@a$>)A4$='AF$=x@}$=hA3$>4@v$=QAC$=RA$$=q@s$
Risen Longrunner|A2kH}'2=H}&27He&2pHl%2[H^%2DI-$2_Hx$2WHg$2eHm$2oI5$2FHv$
Risen Reaver|B8@C($9*CG$9#Ck$8oC@$8iC6$9+Cs$8}D0$8TC8$
Risen Soldier|A9VAM59YA?(9XAV$
Risen Villager|A1o65)
Risen Vrykul Ancestor|A'1*V''9*9&'&*B&'-*/%'G*b%'>*S$&v*R$&t)q$'C*D$&o**$
Risen Wintergarde Defender|A2@6+'2f61%2U6>$2Z5t$
Risen Wintergarde Mage|A1N4p&1m4c%1k4B$1f4p$284y$1O5.$1q5$$1`5($1R5N$1O4Y$
Risen Wintergarde Miner|A2G60)2Y5w'2q6/'2c69&2n6$$2S6:$2U6+$
Riven Widow|(.5/Z(.A/z&.#/S%.M/a%/$/j$
Riven Widow Cocoon|U.C/8%.(/N%.%/g%.w/k%.A0($.D/`$-n/S$._/_$.4/^$.N/w$.F/n$.;/Q$.4/s$-{/Z$.6/h$
River Thresher|(2{3?'3(32%2u3+%
Roanauk Icemist|G2g>r$
Rockfang|(-(Jj$
Rocknar|70RCW$
Rodin the Reckless|A'>*J$
Rohesia Werner|F0F6a$
Rokir|B8O>($
Romping Rhino|(>T0X'>=0W$>'0?$=j0E$>N1.$
Rotclaw|(?E@2$
Rotgill|A,00X$
Rothin the Decaying|F3l=s$
Rotting Storm Giant|B3W9z$369d$319t$3=:+$3[9Z$3l9i$31:6$3>:H$
Ruby Guardian|.1Q;L$29;<$2*;_$1X;Z$
Ruby Keeper|.1{:d$2+;'$1w;Z$20;W$1S;V$20;?$2C;($
Ruby Watcher|.1P:g%25:L%1{:T$1_;($1_<$$1S<#$
Rune Reaver|F5W*{&4.+{&4P+O&4p,)&5=+J%5E+0%5(+c$5J+E$
Rune-Smith Durar|F1;*:$
Rune-Smith Kathorn|F1&){$
Runed Giant|=2G)W%1h)`$6G*{$6I+6$6V++$6@*s$1d)3$30+)$3=*1$2d*8$6<+5$5u+J$2C*E$3a+_$3_+5$3@*_$1s).$6)*u$1v*+$6:+%$6*+3$2K*X$3+*C$5w+;$3{+K$4)+2$3s*t$3#*c$3w+?$
Runed Stone Giant|=-{(6%.3(*$-R(^$-c(Q$-S(6$
Runic Battle Golem|74T+w'4f+}&4N+[%4h+l%4F+x%4s+x$4^,.$4E+f$4:,#$4[+U$46+r$
Runic Lightning Gunner|F18*#%1@*4$0p*F$0r*:$
Runic War Golem|714*1'1V*+&0j*7%0{*J$1')o$0S*1$0e)s$0p*,$1+*'$1V*@$0b*)$
Rustler Burnhoof|G54<($
Sabetta Ward|F.?*2$
Sack of Relics|U-&/E%-4/?$-//1$,w/0$
Sacrificed Aspirant|F?B=,,
Saedelin Whitedawn|F7Q:F$
Sagai|F/9J($
Sairuk|F/(;2$
Sand Turtle|(/4KY$.sKT$/9Ki$.}Kh$.FKQ$
Sani'i|F0a2$$
Sapph|B9s=5$
Sapphire Hive Drone|(5[D`.5EDW*5;E2)5XDr'4zDz&5-FY&4zEQ&4iEU&4tEl&4kE}&5-D{&4jDu&5.Ej&4}E`&5/Ew&5JFV&57Dj&5lE?&5;DV%5/Dd%
Sapphire Hive Queen|(5FE7$
Sapphire Hive Wasp|(4lEr'5^Da&5EDb&4xEN&5&Ea&5MDr&4gDt%5FE&%4lE3%50Do%5&Eo%4tE#%5+E}%4aF4%53DI%5dDy%4{F-%5)E*%4gF#$54EV$4cEe$4zDR$5-FO$5>FO$5AF>$5,DR$4aES$4kEW$5%Dt$5'Da$5?F+$4mF;$4wDl$52Fc$57DV$5@E@$5bEO$59Fq$50F-$5ZEg$5mD2$5JF^$4dDf$5QFx$
Saragosa|.2ULt$
Saramer Whitewillow|F1/>6$
Sarathstra|B3K:g$
Saree|F7Z.H$
Saronite Horror|U1R/2%1X/=$1c/?$
Saronite Shaper|B9f=n$
Savage Hill Brute|F8z6g(9667'8a7D'9%6p$986+$8k7G$8X68$8r7P$8o6*$8S6'$
Savage Hill Mystic|F8a7I%9+6h%9:63$
Savage Hill Scavenger|F8V5r%8S6f$8d5}$9+6:$9-6c$8T6u$8h7M$8w5j$8U6,$8C6t$8o5w$9-60$8D6S$9?6.$8E5w$8g5l$9>6<$
Savage Proto-Drake|(:N=F%;E=h$;o>#$;t>:$;l>M$
Scalder|73RJ%$
Scalesworn Elite|.2GLD(2EL4%2TL@$2=LN$2NLM$2-LG$2%LO$2HLc$2'L8$
Scarlet Highlord Daion|H4e7R$4:6r$2v5D$4D7H$
Scarlet Ivy|7,r+[+,k+m)-/+q(,{+Q'-/+_&,z+c$,f+Y$-$+w$,y+n$,r+{$
Scarlet Onslaught Prisoner|F0F6Z$
Scavenge-bot 004-A8|P2xFX&34G5&2QFL&3?G&&2XF@%3#FM$32FD$2:FI$2jFD$2tFq$2YFw$2vG#$37F<$2-F?$2}G1$3)FD$2sFg$2hFW$2iG9$2dFc$2eFq$
Scavenge-bot 005-B6|P0vG'%1GFT%0zG:%1&Fn$1%FU$1;F7$1@G,$11G,$0cG3$1XFv$14FH$0dG&$11Ft$18FZ$1FF@$
Scavenging Geist|A;_<X(;U<E';z<@';p<Z&;q<(&;X<*&<&<%&;y<^%;g<;%;a;{$;X<:$;g<e$;o<j$;I<6$;q<0$;<<5$;L<Y$;i<J$;C;m$<,<a$<0<j$;T;q$;D<-$;g;q$;F<Q$;N;z$;<<B$
Scion of Quetz'lun|)7A,3$7q+h$7o,T$7A,m$7A,}$7?+y$7q,$$7=,L$7O,J$7`,2$7_,m$7O-2$7h,B$7/+n$7?,X$79,B$7O,s$7b+x$7_,{$70,'$7,,[$
Scion of Storm|7>G0^'>I0q&>;0e%>d0n%>_0Q%>^0D$>O0;$>j0Y$>/0@$
Scourge Banner-Bearer|A<:?g%;d?^%;Q@?%;g@0$<1@b$;k@@$;u?c$;:@W$;I?d$<H@h$<Z@I$;S@4$<8@,$<.?y$<%@<$;1@*$;q@z$<(@^$;D@u$<@@K$;c?z$;W@V$<$@q$;6@>$;<@z$;A@>$;_A,$;h@O$;Q@H$;V@q$;H?s$
Scourge Bomb|U9%=m'9;=e&9:=@&
Scourge Converter|A=H>z&=c?;%=Q>v$==>z$=4?k$=I?Z$=F?t$=4??$<p?E$=2?+$<q?;$<b?=$=`?S$=2?U$=,>m$=S?X$=`>o$<n>i$<g?$$=??.$=c>z$=@?d$=.?J$
Scourge Corpserender|A45.e$3B2K$4+.n$3,2[$
Scourge Deathspeaker|F3?2d(3=2l&
Scourge Plague Spreader|X-nK2$.ZJk$.7K5$
Scourge Prisoner|F/wJs'/SK#&/uK)%/iJk$/sJK$0%JX$/aK<$/gJ{$/dK+$0(JM$/DJv$/dJa$0(Je$
Scourge Siegesmith|A1{5M+1o4Y'185W&1W59%2-5d%2;5?%1H4^%2/4v%1_4s%1r5*%2(5P$1I5m$
Scourge Soulbinder|A:x?t%;.?_%:u?i$:g@R$:l@p$9y@4$:T@V$;)@5$;>@C$;&@S$:j@,$:a?f$:d?s$:u@K$:Y@F$
Scourge Technician|A1B5D(1L5?$
Scourge Test Subject|A1;5F'1J5A&
Scourge War Engineer|A;Y<%';P<9%;@<F%;^<9%;L;z%;[<^$;?<;$;V;m$;J<P$
Scourge War Machine|U<G>d(<Z>V'<W>@&;P<8&<L>U%;[<I%;[;u%<d>R$<`>?$=G=l$=1=G$;l<L$;P;r$<s=<$;i<'$=S=m$;V<,$=9>3$=5=Z$=K=?$;e<@$=U>0$;T;h$=O=Y$<t=L$=8=8$<p>J$
Scourgebeak Fleshripper|A9aBN%9_AT%9uAv%:=BE%9}B&$:.B($:@Bc$:1BY$:1B=$:cBI$9YA9$:WB`$9ZB5$:RBq$:fBn$9nB:$
Scourged Argent Footman|A5C.c%5)/($5,/B$
Scourged Flamespitter|A-LGw3
Scourged Footman|A/.G`,/;GP).{GZ%/GGK$
Scourged Mammoth|A1FC4(1dCQ&1GBD&2ND#&1TCR%2YD@%1tCK%2&CR%2=Cw%1JCI%2LD9%2MDJ%2SD.%2,Cd%2=C_%2@D0%2bDN$3&DO$1>B8$0pCL$3OE3$1_By$23CQ$2vDY$2PCt$2wD6$1[B[$3'D[$3AE($1QBg$2sDF$2*CH$1ZCA$
Scourging Crystal|U,S0e$.,0g$-S0s$-=0v$-m0a$,m0p$
Scout Captain Daelin|G5Z6z$
Scout Captain Elsia|G766^$
Scout Knowles's Mount|()P-#$
Scrapper Zartson|G66E?$
Scribe Whitman|F7n:z$
Seasoned Buccaneer|F&U.I%
Sebastian Crane|F,W&x$
Seething Hate|W1N/<$2D0Z$2S0s$
Seething Revenant|7;^.=%;p/^$<(/h$<J/N$<>/<$;r.6$;g.h$<(/A$<J/q$<Q/^$;i.2$<8/f$;q/n$;`.H$;o/0$;j.=$<)/T$
Segacedi|(8+:4$
Selas|G41(Y$
Sen'jin Champion|F?B;f$
Sen'jin Valiant|F?B:V%?.:}$?c;1$??;D$?a;c$
Sentry Worg|(>{AO$>>BA$;1EC$=2BC$=GC($
Sentry-bot 57-K|P28Ez&2qG@&2LEm&31G@&2:FY&2TF}&3@FC&3LG6&2yF-&2BFn&2_F<&20F0%2'FU%26Ek%32F4%3TF}%2fEs%2$FF%3BGB$2aG@$3?F4$2nF%$2bG/$3VFo$3SFe$3KF[$3BFW$
Sepulchral Overseer|B.Y.O$/(.-$
Serfex the Reaver|(4lEw$5)E*$4tD}$4{F-$
Sergeant Bonesnap|F3z22$
Sergeant Daelian|F4B,V$
Sergeant Lorric|F+K&O$
Sergeant Tyric|F4A,V$
Serpent Defender|(4$.f%3v.}%4+.[$4..<$4).I$48.[$3n.q$3o.^$4:.B$4(/%$44/#$4?.Q$4..,$
Servant of Drakuru|A9%2E&8f2P%8M29%8P2D$8B2E$9*23$882>$8,26$9%2R$8$2E$7x2S$8r2N$8H2Q$8`26$7{2;$
Servant of Freya|77kD+37}D328,DD/8sF+,8{F1'8&DN%7eD%$7pD5$8.D8$8jF*$6&Es$7DG4$71FT$7vE[$6=F=$5zFy$6}Eh$7+EM$6QEB$5}F&$6;F+$6+G'$7yFG$7PE>$76G5$7<Et$7GFy$
Servitor Shade|A-Q0r(-=0u(.-0c&,S0a&,m0o&-m0`&
Sethyel|G0T2B$
Shade of Arugal|B4>(C$
Shadow Adept|F:><)(:R;n':4;Y&:;;e&:5;}%
Shadow Channeler|F>G>G'>F>y'>Q>y%
Shadow Vault Abomination|A>i@L$>[@K$
Shadow Vault Assaulter|A>k@M%
Shadow Vault Boneguard|G?Z@,%?4@<%>x@V%?)@K$
Shadow Vault Gryphon|A?0@9%
Shadow Vault Skirmisher|A>k@M&>Z@O$
Shadow of Thel'zan the Duskbringer|B1S6D$
Shalewing|A8n2y$
Shandaral Druid Spirit|A6S6C(6p7%&6B6x%6d6?$6F6A$6A6_$6`5{$
Shandaral Hunter Spirit|A6q7'*6Y6'&6n5^%6I6<%6,6g$646n$6B6J$
Shandaral Spirit Wolf|A6,6g$6r7.$6o5a$
Shandaral Warrior Spirit|A6F6>&6`5{&6:6O&6:6v%6B6V$6D7%$6w7($6n7.$6d7%$
Shango|(8sH=$
Shardhorn Rhino|(8AHe%8UHY%7$Ha%7iID%8TH9%8cH:%7jHq$7AIF$72IP$8HHW$8-HL$7ZG[$7RIH$7nI2$8#I%$7jGP$7<H5$7BI2$77H?$8`HF$
Shardtooth|(=K03$
Shatterhorn|F.h*7$
Shattertusk Bull|(9QDp$92Di$:.Ej$8qE+$9+EG$8xE@$9pEQ$9VEJ$9WE7$9UGV$9DG,$9CE`$8LEc$9jE:$8LF%$9eDz$92EW$9AFq$9OE&$
Shattertusk Calf|(93EY%8JF'%
Shattertusk Mammoth|(8KF'&93E[%8SEr$:)Ev$9GGk$98Fx$9<E<$97DX$8oEL$9CEj$9%EP$9+G4$9sEs$9XEr$9cGE$8@Es$9LEr$9CEL$9wEb$9bG[$9#E.$9FG<$
Shocuul|I?T:U$
Shokavis|F8%9t$
Sholazar Guardian|77LB@'7UA<&7UAQ&7PA}%7aAA$
Shoveltusk|(),(9&*}'*&(B(Y&){-0&(v(o&*t)=&*+,o&(Y+(&+7-,&+;'X&*r(C&'S+z&)3((&+3+Q&'M+&&'a,E&*a(g&*I(c&'@+@&(G'O&)D(k&+-,+&)='j&(^)-&*{'K&+((3&+I.Z&*x'q&*d,G&+3-e&+?(>&(=*s&(o(4&(4)F&)e'p&(3+r&+*.W&+N(*&*u(v&+8(&&(A)N&*h,+%*K'I%(b(u%'s*s%*Y(>%*/'p%+:+m%)D,Y%*_)%%(X,#%(V(C%*c(.%'{+^%(o(T%)0+B%+T.%%)k,V%)G-I%*&(0%
Shoveltusk Calf|('t*q&'v)J&'q+h&*h'g&(Y,#&)Q-f&)m,r&)F'}&*h-Z&*q.a&(q+3&*y.D&(z)'&)Y(K&(v+a&+2.'&)*(l&'a(q&'v+-&+9+j&)$,(&'o,/&'P),&*/'m&(m'O&'u(}&(7,T&(+*l&*J'J&'y,[&(Y,g&(a(v&)>'j%)3+z%+P(+%+8+E%+E-r%*t)?%*c(h%*'(0%),(:%*f,H%+8'X%)j,U%'M+'%(2+t%)4()%'T+x%(^()%+).Y%(G'N%)F,^%)Z(2%+A(;%(/(e%+8-*%);+F%*4(;%*}'s%+3+Q%
Shoveltusk Forager|(,e+<&,++w&-#)z&,H+T&,W)S%-v,H%-Q,9%,[+)%-7/v%,C.3%,Q,6%,1*%%-%,-%,N).%-F+l%-%-d%,^*J%,@,2%-O,U%,=)g%-i,=%,I+H$-b*k$.J+h$-&.;$,5/($-3+D$.)+x$-M-w$,n+-$,P.h$-t*u$+z/6$+y,'$-),E$-**r$-`0&$-`.+$-W+-$-^,L$-.+9$.;0>$+{(r$,Y)d$,c.p$-_+d$-t/u$-N0$$.H,&$,7+x$.O+v$-h/r$,K*C$,T-y$,p,'$-P*e$,h.S$,_.9$-,+.$,X/$$
Shoveltusk Stag|((a)-'*i,,&(F(I&*y's&*%(&%'s+j%(C)H%(t+[%)O-O%'V),%)V(K%'c(o%'w,[%*f'e%(T,&%)O-g%(<*w%*p-6%+F-n%*g,F%*s.Z%+9-)%*P'r%)o,o%+,-O%+P+I%*r(A%+3'{%+P._%'p(u%)F,W%+0.'%(=*`%(V(H%(n,f%*F'I%*J(c%(W,f$'p,/$+<+p$*-'Z$(0+-$(t'u$*5'o$*l)3$+O(*$(v,'$)*(:$'w,7$'d)4$+/'A$*R,M$({'I$'`+D$))+D$(4)I$)3+.$*'-2$({)%$*}(1$
Sifreldar Runekeeper|F:Q5W$:f5Z$:^5B$:35R$
Sifreldar Storm Maiden|F:I5E':G5h&:J5[%:g5T%:<5b$:d5F$:55l$:65B$:X5U$;(5[$:t5C$
Signal Fire Invisman|U2kLj$
Silver Blade Sailor|FA*</(A#<6$
Silver Covenant Agent|F7Z:Z$
Silver Covenant Guardian|F?a:R(?N:W'?X:H$?L:H$?O:v$
Silver Covenant Guardian Mage|G7V:^)7I:e&7T:O%7?:l$
Silver Covenant Hippogryph|(5T7,%?B;/$
Silver Covenant Horseman|F5`6m'5_7,%
Silver Covenant Scout|F5_6o(5e70'5h6V%5a6z%
Silver Covenant Sentinel|F>?:p%7?>V%
Silverbrook Defender|F3Z1j(3k1e&3=1f&3P1m$3+1c$
Silverbrook Hunter|F020,-0'0+&08/x&0-/p%07/m$/w0-$/q/w$/y/n$
Silverbrook Trapper|F3H1N*3h1?&3U1=&3?1P%3_1S%3d13%3S1a%3C19%3<1F%3719%3U1($
Silverbrook Villager|F3a1C)3?1L'3R1/%3H1a%3N1X%3[1Y%3U1N$3n18$
Silvercoat Stag|(2Y+,'1e)Z&5p*O&2<+L&1p,{&2#+J&54*h&2&,u&1R)L&1H,;&1<,*%6;*c%1k+:%1_,x%1N,+%2b+?%50+,%1s)u%39+G%1^)Q$2[+#$2-+C$3d+S$1K,Y$2/,k$3R+[$3N,=$5I*Y$5U*F$2F,u$2%)q$3&,#$1e,m$2>+)$1U,a$5@*Q$2)-6$1K,k$5:*z$3<+y$1>(v$1<)H$2<,}$1C)8$69*J$1o+E$3E,-$3H+`$55+@$5s*W$5S*^$3F+u$18)/$2=,m$2O+Y$2$)g$37,.$3@+T$20+%$6,*R$
Silvermoon Champion|F?C;d$
Silvermoon Valiant|F?@;B$?_;p$?4;#$?f;?$?B:Z$
Simmer|73MHZ$
Sinewy Wolf|(7P9Q&7U9s%7a9V%87:l$7t:g$7U8_$6e8T$6Y9-$7A8c$7d:{$6m:#$7B96$748I$7A:H$7=:n$7r:F$6v9x$
Sinok the Shadowrager|A2F>l$
Sirana Iceshriek|G;+8o$
Sister Colleen Tulley|F8v8Y$
Skeld Drakeson|F*.-O$
Skeletal Archmage|A9[?%&9G>l%9L>}%9X>s$9_?3$9F>R$
Skeletal Constructor|A9mB((9lBJ(9iAr&:aBU&9_BJ%9zB(%;6BF%:5B-%:PBY%9^B@$:nBQ$:xBW$9TAm$:rBe$9mB;$:BBD$:pBE$
Skeletal Craftsman|A:m=2&
Skeletal Footsoldier|B=E=;%=#=x%=*=k%=E=w%=c=o%<m=h%=N=m%<}=3$<s=7$
Skeletal Gryphon, Mount|U6,4t$
Skeletal Reaver|B:B@@+:b?S*:^@3(:z@)(:Z?q(:M@((:`?a&:L@:%:e@)%:J?e%:i?l%;9@,%:`?G$:M?V$:G?u$
Skeletal Runesmith|A9<=R496=i%9[=f$9B=?$
Skeletal Woodcutter|A6[9Z'6b9n&6k9_$
Skirmisher Corpse|U3a0E)300.&2a0Q%3$0'$2w0D$
Skoll|*;I4N$
Skrotee|F0M6R$
Sky Terror|A6[1U&6o1d&6V1a$6f2%$6U1J$6O1h$6e1[$6[1r$6m1P$6p1t$6f1m$
Skybreaker Infantry|F;u<q(
Skybreaker Marine|G7g9}'
Skybreaker Recon Fighter|P=1?U'<g>u%<V?*%=T?(%=C>n$=8>m$=M?[$<u>p$=7>y$=`?>$<t?,$=<>b$=2?*$
Slain Alliance Soldier|F:c<)/:e;f+:k;s(:n;X&:2<'&:0;`&:U<*%:u<&%:J<.%:i;J%9[;w%9o<*%:<<8%:i<6$:%<+$:2<1$:C;x$9y;=$:<;S$:B;b$9w;j$9};H$9v;z$:E;l$
Slain Apothecary|F)x+u$
Slain Cultist|F0_C(*
Slain Trapper|F2i,r&1q2+&
Slain Tualiq Villager|FDP:s'D?:r&CY;J&DL:`&C[;`&D%;+&Cn<#%Ca<2%DT:U$Cd;V$CR;W$CX<%$Cv;9$Di;5$Cm;E$D=:^$Dq;>$Cy<*$Ch;7$Ds:n$D[:g$Cb;p$Da:z$CM;p$Cw:w$D6:n$D@:R$CO;z$D*:m$D4:S$D/:e$Dh:g$
Slain Tuskarr|F(m.e)(z.b$
Slaughtered Drakkari|F3/3?'3&2s&3J2R%3+2N%3E36$382L$3J3F$3.3%$3=3P$2x3-$382y$3F2{$3N2e$2x3>$
Smoldering Construct|A3s=l(4'=[%48=N$4,=n$3t=V$4$>$$4B=M$
Smoldering Geist|A4)=k'3u=a'44=C%4)=b$4#=X$3}=1$4,=5$3{=s$3h=l$43=P$
Smoldering Skeleton|A3o<c(3b<j'3Z<Y%3[<I%3R<c%3j<C%3[<u$3g=9$
Snorts|(:68%$
Snow Tracker Haloke|G0wD9$
Snowblind Devotee|F9Q3_*9Y3u'9/4W'9m3t%9,4'%9i3Z%9^3Y$9/4c$943V$963r$
Snowblind Digger|F9x4z,9v5)%:(4x%:75'$:,5c$:<5g$9g5e$
Snowblind Follower|F9:4`o
Snowblind Ghoul|A8}Ck29$CW28EC%-8lC<,9/Cp(8oCb(8{C{(9=C3(8XC((9$D1(8uCL'8_CE'92CY&96Cq&9'CG&8>Bu&8QC8&98D#&8lCH%8<C0%8JBn%8hC4$8kCY$8pCt$98C[$9.CB$9-CO$9#C>$8;C9$8yDB$
Snowdrift Jormungar|(=y8>$>j89$?A9$$=q7A$=M7P$>E83$?$9&$=p7{$>I8Q$
Snowfall Elk|(1_<@)1z<i(2<<C(2_<;'1{<6'3J<,'1T=Q'3b<('0S7R&2S<q&3g4`&2%<X&0N5X&1I<-&3s6H&0>6Q&1^<u%0c7B%2q<J%0578%1e=L%1J<=%0A4w%3z6Y%1G;j%1d=)%0[7.%31<1%0o<,%2N<=%2i<_%1j<W%1O>%%0M5&%0?4l%37<%%1%;W%26<O%17<L%3?;p%0=7U%2J=(%0A7&%0D5t%0D5j%/Z6z%3u;j%1u<m$0`7T$2X<G$0U5f$/n:t$1g=_$/D;G$0@5[$/u7U$0+7A$3n5,$/G6{$1/=`$
Snowfall Glade Den Mother|F0n;v'0S;C&0T;b&0o;T%/N;k$/m;u$/O<,$/J;}$/m;T$
Snowfall Glade Reaver|F/P;6&0Q;&%0a;9%0l;;%/G;H%0};n%1#;S%0l;b%0K:a$/e;#$/E<8$/y;k$0c;z$/4<*$/=;j$/i:s$/[;4$/B;y$0+;,$/:<7$0K;T$0(;Y$/_;U$/_;n$0E:r$
Snowfall Glade Shaman|F0l<&%0Z;W$07:n$/F<#$0l;Y$/h;a$/c;V$
Snowfall Glade Wolvar|F/X:q&0S;N%0Y;m%/w:v%/f;`%/N<0%0X;@%0u;r%/W:{$1-;I$1$;4$0R:l$/h;'$0J;'$/I;w$/r;5$/S;g$0Y;Z$00;W$0y<7$/c;A$/s;*$/7;x$0J;b$0X:t$/`;N$/l;p$0{;C$0P:a$0q;,$0p<$$/e;6$/t;V$0L;D$0M:U$
Snowpaw|(10>=$
Snowplain Disciple|F0x:8$3}7t$2z8m$1}:4$339H$278n$13:+$0l8V$
Snowplain Shaman|F3Y7f&2T8R%1n8R%0T8X%0s:#%1T:%%
Snowplain Zealot|F0Q8R.2T8R)1U:#)0r:$(3^7c&1h8S&1v8M%
Snowshoe Hare|(0[7F%1+=`%2u<:%3I<(%1;<`%/i7%$/w6j$1^<w$/N6p$19=4$2A=P$0179$1g<P$3v;i$/76c$047R$3_4R$0-6[$1Z=Z$1W=&$4,6'$0{>%$3i;k$0x<Z$4#6E$/t7d$1$<o$3S4{$
Softknuckle|(5rD&)5mCv(
Solstice Hunter|F2j,/*2g,A'2z,6&2g,#$2j,J$2[,F$2V,7$2V+v$2B,<$2a+q$
Son of Hodir|G<=0?&<00^%;{0h%<+0=%;f0R$;o0R$<J1$$;d1*$<%13$;o1)$;n1?$<70*$<.19$<+0O$<70p$<71&$
Sorlof|='w-a$
Sorrow|F7w:J$
Sparksocket AA Cannon|U8F6f(8C6v$8[6c$8X6o$8>6Z$8F6O$8T6Q$
Sparktouched Oracle|F5kHB15fHQ,5fH3*6&HG*6(H3(5MHK'6$HR%5SH6%5rHN$5qH9$67H/$5;Hh$56Hs$5^Hn$
Sparktouched Warrior|F5MHM15sHO+6)HB(5^H9(5IH9'65H0&5{H4&5hHI%5jH6%5cH`%5bHk%57Hr%64HC%5dHy%5VHQ$5iHU$5SHE$5vHZ$59Hg$5@H^$
Spearfang Worg|((L/(&)D/Z&)@/B%(2/O$(_/H$)#/+$(P/`$)0/f$)V/o$(_/a$)N/J$
Spiked Ghoul|A9iB>(:8Ba':JBN'9PAg&:2BG&9rA}&:nBF&:xBU%:^BU%9hBI$9gB%$:FBZ$:hBQ$9WAq$:AB@$9bAc$9^B.$:4Ar$
Spirit of the North|-1jL@$1eLY$
Spore|7-z+I(.3+V'.%+V&-v+>$.)+D$.5+K$
Spotted Hippogryph|(.9,'%,p*q$-@,{$-X+V$+I)-$,U+#$.L+t$-P*c$,<,<$-},<$-j,B$-Y+'$,t*,$,g+<$,K+B$,F,#$.9+g$-1,<$,}+0$-3)s$,D*4$-s+'$+Z)*$-7*P$-c*T$-7+)$,p)u$-P,R$,U*V$-i*{$,3+t$-O,3$-n+D$-7+8$+{,,$-b,)$-s+U$,x*M$,D+Y$,g,<$.#+s$,U*<$
Spotted Hippogryph Hatchling|(.U)g%
Squeeg Idolhunter|F,;/3$
Squirmworm|A6(4r$
Sseratus|X9H11$
Stable Master Mercer|F/(8($
Stabled Explorers' League Pack Mule|(+E/1%
Stabled Horse|(-`GE$
Stabled Hunter Pet|U7v:2)
Stabled Westguard Eagle|(+E/2$
Stabled Westguard Horse|(+B/3$
Stabled Westguard Ram|(+D/2%
Stars' Rest Sentinel|G1=>B71->K(1->;%1D>-%
Steam Cloud|U2pG'$6sBo$5{Ht$5jIO$74I^$62Ez$8zHI$6VIL$64Fm$8-F<$8aEU$9YEI$2dEJ$6RE3$5vDM$9SGm$7jDJ$9=Db$1)Et$7.CH$89Du$8eDk$5tCH$58D1$4eFm$7cHu$7/Bx$1iFQ$
Steam Rager|710E*&1`E<%2;EX%2:Dv%2SEW%1>E3%1iDc%0eDr%2aEa$1@Di$0nE9$2VE&$1nDp$2$Dp$1uE%$2/EQ$2KE^$25E%$2CE($2LE.$1[E0$2*EZ$24E7$1qE9$2:EB$1JD`$1SE7$2,E.$0}E1$2AE3$1sEF$2NDy$2aEQ$1zE4$2$ER$1uDh$1(Dj$2/E@$0tDx$2WE8$1SDg$0qDh$1dE'$2ME>$10Dy$0gE'$1RE&$1JDp$1{EA$1RDY$
Steel Gate - Grapple Target|U-5/D$,w/A$
Steel Gate Archaeologist|F-&/J%,t/?$
Steel Gate Excavator|F,w/;/-(/,+-'/J*-(/7$-5/L$
Steel Gate Flying Machine|P,r/?%,e/>$
Steelfeather|(.?)c$
Steeljaw's Corpse|G2<Hn$
Stitched Brute|B<h=f$=D=y$=a=r$='=x$=@=3$<s=4$=O=l$=)=l$
Stitched Warsong Horror|A.2K2$-mJw$.EJn$.=K($-uJn$.'K.$
Stone Giant|=,c([$-D(Q$,k)>$,Y(u$-K(:$
Storm Giant|=+>(<$(T,O$
Storm Revenant|78YI*%94I%$88IK$9AHd$95HU$8wIE$9?I5$94Ho$9XHC$8uI&$9=Hw$8oI.$9,I@$9=HO$8+Ib$8EII$8>I8$9%Hu$8NIB$83IX$8eI>$9MH@$
Stormcrest Eagle|):779':?7+%:D8O$:77F$:D87$:$7j$:%7z$
Stormcrest Hatchling|(:p8-&;48(%;@7D$:D6D$:88^$:@8f$:R6G$:k6F$;A7b$:C67$:%6C$:26K$;T7W$;?7%$
Stormfleet Deckhand|F-ZGV)-bGb$
Stormforged Artificer|F>(7k*>(7w'>Q7`'>97K&>'8*%>67f%>?7q%>C7V%>,7`$=w7f$<'7:$>(7I$>:8$$
Stormforged Champion|F>O8u%=r8T%=e8q$=o8d$=;8c$>68b$=w8l$=68u$=P8_$=o8u$>58R$>R8e$>%8X$=>8m$
Stormforged Iron Giant|G;z/^$<E/T$;p/K$<8/o$;_/*$;u/j$<[/`$;l.n$
Stormforged Loreseeker|F;&8U&;08i%:n8_%;28V$
Stormforged Magus|F=;8g%=E8Y%=j8Q$=x8Z$>Q8l$>N9#$>)8G$
Stormforged Monitor|F:r8k$
Stormforged Pillager|F;(8R$
Stormforged Raider|F?B8B&?G7{&?-8D%?%88%?*8%%?B87$?C8M$??8,$??9.$?88N$
Stormforged Reaver|P>}8@'?G7v&?)8K$?>8#$?88Q$>u8*$?B8L$?;8D$?289$
Stormforged Saboteur|F=81n(=I1h%=)2#%=>1c$=31e$<o2-$
Stormforged Taskmaster|F=N8C&=P8N$=S88$==8W$=98N$
Stormforged Tracker|F;X6H(;d6A$
Stormforged War Golem|P>*7:%=n7f%>l7u%>D7R$=y7U$>28N$>(8l$>U8%$>I8l$>L7^$=a8`$>47l$>W8n$=p7P$>78j$=?8_$>37x$>?8d$>N8Y$>/8.$
Stormpeak Hatchling|-;54Z(
Stormpeak Wyrm|-;t4V&;S4}%;l43$<I4{$<25=$<)4l$;04N$=+4S$=.4B$<)4L$<@5/$<M4T$<O47$;e4J$<U4M$<I4f$<l3x$;p3r$<*4*$;s4H$<o4>$<03v$;d4n$;U4Q$;R4n$
Stormrider|7>N8D&=r70%=U7{%=l8%$=f7`$=`7u$>j8q$?%8c$=M7q$>[8/$>z8S$?.8^$=T7i$>c8N$>D8/$=n7A$>B8C$>p8:$=T7G$=m88$>i8A$?-9)$
Stormwatcher|795H{$9%I&$8sIE$7fJ,$
Stormwind Champion|F?E;a$
Stormwind Valiant|F?C;>%?T:Z%?b;F$?[;q$?3;#$
Stranded Thresher|(6cF6&6mFK$6LCJ$6JC?$6WCB$
Subterranean Thresher|(5E+D$5N+)$5F+7$
Summoned Soldier|A9VAH(
Sunreaver Agent|F8):2$
Sunreaver Dragonhawk|)7.6Y%?C;-$
Sunreaver Guardian|F?8:R)?G:L&?I:[%?G:v$
Sunreaver Guardian Mage|G8):0*86:0&7}:(%7t:<%8/:8$
Sunreaver Hawkrider|F7/6d(756P&
Sunreaver Scout|F736M)726m)
Sunreaver War Mage|F>A:i%7:>Q%
Surge Needle Sorcerer|F0b?h,0b?W'0q?e%0T?m%0l?R%0c@#$
Swift Alliance Steed|(?P;D%
Swift Green Gryphon|(-fG:$
Swift Green Wind Rider|(/*J#$
Swift Horde Wolf|(?P;E%
Swift Purple Wind Rider|(/,J%$
Swift Red Gryphon|(-eG;$
Swift Yellow Wind Rider|(/1J*$
Syreian the Bonecarver|H3D+r$2l+Q$3W+%$4<+4$3q+e$3++L$
Tabea|F7_:c$
Tallhorn Stag|(2n/')1X1?)2z.y'3M.{'2H0F'2P1X'/d27'2-.T&3S2<&1p/,&1_/m&2Z17&1;1L&3X.f&3Q3j&25/,&4A2#%1406%3O0o%0R/v%2a1Y%/W2/%/t0U%3e.q%1q/n%0>0m%0I0q%2T-&%/{3U%3%-,%/s3>%/h3M%0)0N%3U20%0o0&%120N%1.0$%0O0B%0333%1p.y%2j1Q%020W%1c/3%2</}%39.l%2R29%2D1l%0*3F%/q2<%2.0_%3t1q%0S0_%3C27%1P1k%0Z2S%1M0a%/r2n%321P%1J1S%1m0[%
Talonshrike|(+z-N$
Talramas Abomination|A3hEX&3MES$3jE}$3ZEn$3oEP$
Tamed Proto-Whelp|-*+-f$
Tamed Shoveltusk|(+d*Y'+r*U%,B*c$+Y*M$,)*Q$,Q*b$+r*}$,-+%$
Tanaika|F)E08$
Tanak|G6;EK$
Tanathal|G0ZC*$
Tara Cooper|F(K+e$
Tarralikitak|F/SD1$
Tatjana's Horse|(2d,1$
Tattered Abomination|A1L5?&1_5G$1M5*$1;5H$
Tattooed Marcy|F&s.T$
Taunka Huntsman|F4v<=%57<*%
Taunka Orphan|F24<j*
Taunka Pack Kodo|(22,=%2A=2%
Taunka Soldier|F2==,*21=6(
Taunka Windfury|G4w<=&5@<;%
Taunka'le Brave|G1)D3&1$DK%1Y@p%1BDN%15DJ%0zD5$1/D@$
Taunka'le Evacuee|F19B_+1'D/)16BO'1'B&'18CH&1,Bb%1*BX$1'At$
Taunka'le Longrunner|G0iD)%22DJ%0SE2$0aE>$
Taunka'le Pack Kodo|(1+D0%0tBH$1%C=$1*Ap$
Tempus Wyrm|.2k7B&3)7H%2t77$
Terror Spinner|*:?,`%9s+f$
Thalgran Blightbringer|B8@D%$
Thane Illskar|F=PB6$
Thane Torvald Eriksson|G/b1F$
Thane Ufrang the Mighty|F?5@u$
The Anvil|80a*+$
The Black Knight|F?O:5$
The Iron Watcher|G?,2}$
Theresa Wolf|F7v:Y$
Thexal Deathchill|B9G>p$
Thiassi the Lightning Bringer|B3h:5$
Thornvine Creeper|7..+X'-v+X%-y+A%.,+F%-t+L%.A+Z%.5+M$-l+B$.%+b$
Thorvald|F(?,V$
Thrym|B6f4'$
Thulrin|F-xGT$
Thunder Bluff Valiant|F?A:X%?i;/$
Tiffany Cartier|F7y:Z$
Time-Lost Proto Drake|/:I3q$;%79$9`6[$9X6}$
Tiri|F9S-n$
Titan Sentry|P7QAo$7WBC$
Tivax the Breaker|A2y>[$2x?+$
Tohfo Skyhoof|F/.J&$
Torgo the Younger|F7I:.$
Tormented Drakkari|F5'4`,464^(4,4i&5&4z&4i4n%5%5*$444o$
Torseg the Exiled|=9(7;$
Torturer LeCraft|F/K7i$
Tournament Hippogryph|(>v:}&?j:7&?E;{&?>:}%?X:}%?>:d%?W:b%?+:O$
Tracker Thulin|F<&4$$
Tradesman Kontor|F23=*$
Trained Plaguehound|2,U'%'
Transformed Warhorse|A0R6l$
Trapdoor Crawler|(8(1I%7^1I%8A1g$5/0J$8<1L$7m1w$831T$821C$8=0S$8A1U$950V$9H0X$8o0G$7o1V$5009$8L0X$8+0z$8n0V$4o/d$8%1d$8L1d$8L0F$890{$8y2&$8d1}$9%0V$5/0%$7t1g$5#/p$7k1?$8Z0G$7V1w$8^0V$8:0l$8B1v$890E$9V0W$4}0.$851f$
Trapped Animal|(-k+i%.Z+p%-`,M%-d+)%.%,R$-Y+q$.9+Q$,m)q$.W+4$-I,[$-E,G$,u*@$-O,i$.4+v$-q*r$-f,6$,s+8$.'+W$-m+H$.P*M$.**q$-@+u$-P+I$-[+[$.2,P$,}*}$-9,,$-f+A$.,,Y$.M,$$.N)Z$-$+x$.F-G$-}*j$-y+J$-**4$,h+O$-e*_$-;+$$.i*Y$-3+V$-#+J$-Z*o$-[,^$,i+c$-t,L$.1,}$
Trapped Mammoth Calf|(0dGq$18GI$0gH/$1mH)$1WGQ$0NGu$1BGd$2HGs$2.Gm$1gG7$2eG{$2jH=$0{H-$1'Ga$0{Gs$2)H7$1xGP$1QG@$1#GO$
Trapped Wintergarde Villager|F1g6&+1b6<*1T6)%1u60%
Trixy Trixerton|F1W6U$
Trizormu|-1;9<$
Tuff Gorehoof|F7q:V$
Tukemuth|*0d:E$209Z$0}7y$3-8<$1w7q$3B7t$2y9T$3n8'$
Tundra Crawler|(1dCC%2GDE$2jDe$2=CX$32D`$2.C_$
Tundra Ram|(<9/:$;X/:$<z/H$<p/Z$<e/c$<L/>$<$/:$<Z/9$<k/J$<//@$
Tundra Scavenger|(0Z7R&0?7_%38;u%3=7&%2$:/%3u;f%218C%018F%0w::%1C:.%2<<=%2@8Y%318O%2i<:%3m81%0Q7T$0,7a$1B<'$2L<c$/s7R$2b<J$1p<'$2T<S$3i;i$1#7;$3{6c$36;f$3j6x$1&7M$
Tundra Wolf|(-HJV'-0J_&-FJI%-4Jo%-9JN%-LJf$-TJ:$-.JK$->Jd$-dJ<$-VJW$
Tunka'lo Brave|G=K05&=D0W&
Turgid the Vile|B2,52$
Turgore|F2/3&$
Ug'thor Bloodfrenzy|F/8Ij$
Ulf the Bloodletter|F+W(c$
Umbral Brute|A93=O&9?=O%96=Y$9+=m$9Y=f$9==<$
Unbound Ancient|87&7,$6}7=$657Q$
Unbound Corrupter|F6y6#(6n6O&6i6k%7*5w$6^6Z$6i6<$6j6w$6;6'$
Unbound Dryad|F6$7'%6D7=%6R8/$6>7x$6R6-$6u7p$6x7O$6g8.$6<7)$687U$6R69$6V6P$7$8#$
Unbound Ent|76o6[%6i5r%6z7Z%6r5`%6o6l%7#5j%677q$6`8.$656<$6-7G$627_$6C7u$6#6L$6'70$6(6m$6078$6J8.$6D7F$6;7Q$6:75$6t7m$
Unbound Seer|F7U9*&7b99&7a8y%7i9($
Unbound Trickster|F6w6T%6e6[%6t6u%7&6,%6n5t%6o6d%6n6D$6y6=$7%5q$
Undead Miner|A4_-G(4q-H(4z-P%4F-1$
Under-King Anub'et'kan|B2x>w$
Underbelly Croc|(8$:K$
Undercity Champion|F?B;f$
Undercity Valiant|F?i;0$?[;q$?4;+$?[;N$?C:[$??;=$
Undying Aggressor|A.BJz5-vJz5./K22.&K1%.:K($-pJq$-oK($.;Jq$.%K9$.7K9$
Undying Minion|A:1;z+:-;Y':=;w&:8;c$:U<Z$
Unliving Swine|A/oJU)/{Ja'/6K*'/DK0&/lK$&/iK<&/KK@&/:K<%/vK7%02JU%/RK2%/KJg%/[K'$0%Jx$/^K<$0,Jd$/oK,$/CJy$0&JA$/3KH$
Unstable Mur'ghoul|A-s0d&-D0j%-Q0x%.20j$.;0f$-90h$,d0d$
Unu'pe Spearman|F/{D<&/ID)%/lD:$/oDG$/sD+$/YD#$/`DF$/cCp$/lCw$
Unu'pe Turtle Rider|F/qCs$/ZDC$/jCl$/bD3$
Unu'pe Villager|F/SC}&/[D*$/aD@$/fD0$/{D2$/GD.$
Urgreth of the Thousand Tombs|D8tCW$
Ursus Mauler|(4Y-_(4e-_$4s-b$
Usuri Brightcoin|F7_:a$
Uukkarnit|F)V06$
Val'kyr Overseer|A)U+2'
Val'kyr Taskmistress|A;/>.&;8=t%;0>@%;'>7$;-=}$:y>C$:v>5$
Val'kyr Watcher|A)Y*y')q*r')c*X$)_*N$)h*m$)Z*h$
Valduran the Stormborn|G=58v$
Valgarde Cannoneer|F).*7'
Valgarde Captive|G){(z&
Valgarde Defender|G({*>)).*V'(x*/')=*L&(g*Q%(v*T%*f)T%).*>%):*U$(s*E$
Valgarde Defender Corpse|U*O*E$
Valgarde Laborer|F).*J*
Valgarde Yeoman|F(z*5&(}*E$
Valhalas Vargul|A=eB#2=qAp%>>Be%>uBc$=yA{$>'B&$>dBp$?,B:$>#Af$>1B3$>HBr$>tBK$>&Bu$
Valiance Keep Cannoneer|F-^Gn%-JGB$-QGe$-sG`$-iG_$
Valiance Keep Defender|F-?Gk%-fG7$-_Gw$
Valiance Keep Fisherman|F.(G@$-sG0$-fG.$
Valiance Keep Footman|F-DG[6-xGG+-PGP(-qH,(-RH('.'H(&-7H8&.+Gn&-:GY%-8Ga%-kGM%-TGZ$-hH($-@HD$->H&$-sGu$-^Gw$-6HD$
Valiance Keep Rifleman|F-DH1+-wH%(-mGy(-^H,(-JGm(-IH*%
Valiance Keep Worker|F-oGL'-yGQ%.(GE$
Valiant Bressia|F?H:Y$
Valiant Laradia|F?N:Y$
Valkyrion Aspirant|F;{87&<,9,&<49:%<:8P%<69,$;v8S$;i8U$<78o$
Vanessa Sellers|F7p:`$
Vanthryn the Merciless|G23Bv$
Varg|(,k.i$
Vargul Blighthound|(6w44$7*4W$7&4M$7.4w$744C$733[$7?4y$7U4n$774r$7t4S$6x4)$7h4B$7k4_$7E4p$6h4=$7c4f$
Vargul Deathwaker|A7<5#$7W4F$7{4<$7h4/$7o4%$6r40$7_4t$
Vargul Plaguetalon|A7a4$$7T4L$774N$
Vargul Runelord|A7M4P%7Q4C$7f3y$
Vargul Slayer|A7y3k%7+4L$7748$833d$7b4/$7f3y$8(4)$8=3;$863{$8?3P$7E42$7j4R$7V4b$7k3[$7:4a$7Y46$
Vargul Wanderer|A;/?[+:}?t';/?p%:q?O%;,@O%;:@>%:n@9$:{@4$:m@+$:l@R$;)@'$
Varidus the Flenser|G00K0$
Varlam|G4Y(i$
Vasarin Redmorn|F?5:N$
Vengeance Bringer|F+X(K1+y',-+Z(^)+d(M(+r&w(+e'1',2'>'+h(D%+u'@$+b'#$
Vengeance Landing Assassin|F+u)@%
Vengeance Landing Cannoneer|F,Q'.&
Vengeance Landing Deathguard|G,f',%,{'*%,s&t%,o'7%,Y'#%
Vengeful Geist|A1o6*/1i69-1b6%*1R60*1{6(&1U6'$1Z6?$1a64$1x5t$
Vengeful Kvaldir Spirit|A'S&Q('_&U$'P&c$
Vengeful Taunka Spirit|A1@B7,1GBF(1<Bo(1+Ar(1OAn(1HB$'1%B('1LB6&1LA^&1ZB,%0sBD%0yB7%1,B($0kB2$0jB$$1ZAZ$0vAu$1aA{$0mBU$
Venomspite Deathguard|G0J6a&0R6P%0M6p%0P6Z$
Venomspite Riding Bat|U0O6e%
Venomtip|(7^E8$
Venture Co. Corpse|F3d/v$
Venture Co. Evacuee|F.s3%2
Venture Co. Excavator|F8'Ge+81H)*7yHB(85Gt(7}Gp&7uGz&88H3%7sG`%7gGf%7{H3%83Gd$
Venture Co. Ruffian|F7qGi'8'H*&84H*%7gG`$7rGZ$8$H9$81H4$8.Ga$7}Gs$88Gg$8/Gt$
Venture Co. Straggler|F/@3;2/?3%,/$2g*/(3*%
Veranus|.@&6K$
Vern|,7t::$
Veteran Crusader Aliocha Segard|G9)8L$
Vicious Geist|A:i;w*:q;j):d<5):o;Z(:q<(&:`<)%:{;p$:r<4$:y;Q$
Vigdis the War Maiden|H)7'm%*)(-$+Z(*$*C(8$*e(m$
Vile Creeper|A9yBG$9[A}$:,Ai$9aAf$:4A_$:HBW$:_BW$:yBS$:#B*$:4B+$
Vile Torturer|F>/>G'=w>X%>.>=$>/>Q$={>f$
Violet Hold Guard|G7Q:.'7J:#'
Violetta|F7I:Q$
Vladek|F040&$
Void Summoner|F>@>A$>V>6$>U>&$>G>/$>[=w$><>K$
Volgur|F=NB.$
Vrok|F4)Hp$
Vrykul Corpse|F+x)=&
Vrykul Harpoon Gun|U)s)R$*+)O$
Vrykul Necrolord|A=4;S%=4:l$=`;x$=-;h$=c<6$<q;)$=:;}$=f;e$=P;e$<h;/$=E;F$<h:k$=N<%$=b;S$
Vrykul Soul|A.C/>%.e/E%._/O%.R/C$.R/Q$.$.`$...l$.F/+$.7.w$.L/3$.J/J$.8/I$
Vyragosa|/:I3q$;%79$9`6[$9X6}$
Wailing Soul|A1C5i&1>5y$1T5}$1L6&$
Wailing Winds|7?$1F)>k1:)>q1H$
Wanathan|F8%9t$
Wandering Shadow|74RCp'4WCJ&4jC6&4HCK%43C<%4+CJ%4TCU$4WCe$3wC7$4ICb$4xC($5-C6$4BCU$5%CV$4MD%$4JC=$4uC=$4pCZ$4?C?$4_C[$4DC0$4_C/$5@CB$4gCd$4VD)$5?C3$4>Ce$4:CJ$46CZ$4(C7$4SC-$4xCH$5/CL$4QC6$
War Kodo|(56<)&
Warbringer Goredrak|-1xL}$
Warden of the Chamber|-1)9A%1N90%179.%1J9X%139V%
Warlord Zim'bo|F313;$
Warlord Zol'Maz|G9x-O$
Warmage Archus|F1*I@$
Warmage Austin|F1%I?$
Warmage Calandra|F1MKN$
Warmage Halister|G7V;N$
Warmage Hollister|F1KKO$
Warmage Ilsudria|G7V;S$
Warmage Kath'leen|F7u:p$
Warmage Lukems|G7b:i$
Warmage Moran|F1%IF$
Warmage Mumplina|G7b:j$
Warmage Preston|F1+I<$
Warmage Sarina|G7V;J$
Warmage Silva|F7k:k$
Warmage Watkins|F1KKM$
Warmage Yurias|G7X;K$
Warp-Huntress Kula|F7h:7$
Warsong Aberration|A/`K-$/GJt$/+K,$01J`$/CJg$/5KF$00JM$
Warsong Battleguard|F/=J1//QIs+/5J@).IJ-)/,Iu)/IJ:(/3J''/%J(&/.J>%/BIn%/9L2%/SJD%.tIp%/FJ-$/,JI$
Warsong Blacksmith|F/.J3.
Warsong Captain|G/$Ir$
Warsong Caravan Guard|F3%I%&
Warsong Elite|G54<D)
Warsong Hold Grunt|F=U6I&=[6P$
Warsong Hold Peon|F/(J&*
Warsong Honor Guard|G/=J10/DJ1)/8J9$
Warsong Marksman|F/NI{'.zIl'.zJ0&/HK{&/XKg&/^Kw%.yIz%/.JE%/XL*$/qKa$
Warsong Peon|G5O<-/5Q;{)5.<?%
Warsong Scout|F/EJf$
Warsong Shaman|G4x<9$
Warsong Swine|(/9Im4
Warsong Wind Rider|F/5I})
Warsong Worg|(/2JA'
Wastes Digger|A3l:Z,3%:W,3k9M)459w)3b:e&3c9H%3Z9N%3q:R$3+:`$2}:K$3s9X$
Wastes Scavenger|A3_9u-3Q9p+3B9_(3Z:,&3a9e&3W:2$3;9i$3K9[$3L:-$
Wastes Taskmaster|F30:_%3b:d$4<9q$3^9M$3#:S$
Water Terror|7<}BO-=0BM%<oBU$
Wavecrest Mariner|FBL;7-
Weathered Flying Machine|P8l5W$
Westfall Brigade Elite|G.w2E&/(28%.p2.%.f2@%.Z27$.e2($
Westfall Brigade Footman|F42,_84+,P&4.,i%4>,Z$
Westfall Brigade Infantry|F3`/l'2`/u&2Y/e&3q/h%3i/x%2O06%3m/[%2Y/W$2t/I$2x/^$3H/`$3[/2$3l/E$4#/H$2W0+$3m/8$2l/U$2g/H$
Westfall Brigade Marine|F/133-.h2v)//2z(/@31&/'2p&.t2a&/[3_&/N2q%/T3:%.k2n$.w2m$/22n$/S2I$/62[$/[2i$/a3,$/42P$/C2A$/M2=$/W3H$/i3B$.`2^$.g2T$/82C$/G3I$/B2J$
Westfall Brigade Scout|F40,l$4.,P$
Westfall Infantry Corpse|U2b/E)3/0/'370L$2[0Q$2w0C$2g0U$3=0.$2{0R$
Westguard Bombardier|F+%/V%
Westguard Cannoneer|F+,/['+).j&+0/O%+6.h%+(/R$
Westguard Cavalryman|G+;.0&
Westguard Crossbowman|G+C/#)+Q/6)*}/+'+-/O&+4/Y%+&/S$
Westguard Defender|G+-/WQ+,.i*+1/'*+C/L(+7/j&+(/`%+3/K%+=/?%+*/6%+#/W$+:.g$+>/2$
Westguard Gryphon|(+-/5%
Westguard Lumberjack|F+$.s'+7.r'+H.t&+L.h$
Westguard Officer|G+./V'+&/)$+6.h$+C/#$+Q/:$+*.k$
Westguard Rifleman|F,k/J%
Westguard Worker|F+$/<6+5/D%+E/T%
Whispering Wind|72x@G%2f@6%3T>I%2Z?L%3?>O%2x?j%3_BZ$3HBE$3?>q$2z><$32A^$3MB[$3UA($3=?2$3nBx$3JA>$3IB.$3'?v$3B?M$3cBk$3?>c$32?=$3@A2$2k@q$2w@_$2vAE$38>H$3P@6$2eA6$3%@g$3?@G$3.>?$3IAo$3>Bb$3??Z$3MBt$
Wild Shoveltusk|(+T*=,+z+*)+S*S&+I*L$+i*=$
Wild Worg|(,1'm&,B'm$,M't$,C(&$,6'y$,5'V$,T'g$
Wildervar Miner|F.P*D(.^*?&
Wildervar Sentry|G-{*N*.1*$).'*;(.3*L'.:)l'.>*>%.E*F%.0*4$.=*/$
Wildervar Worker|F.<)y-.1*<+
Willard Blauvelt|F7_:;$
Wind Tamer|F.f,7%
Wind Tamer Oril|F1?DX$
Wind Trader Mu'fah|F0o?z$
Windan of the Kvaldir|A&y){$
Windle Sparkshine|F7V:Q$
Winter's Sister|F16>/%15>J%1G>@$1)>7$
Winterfin Oracle|F2nJG&3<J;&2^JW%3JJG%3HJj$2eJx$3,J/$3TJd$2LJa$2aJH$2`Je$31JO$2HJk$2SJu$3KJ9$
Winterfin Shorestriker|F3WJ5'3HIy&3=J/&3PJ'%3aJ;%3MJN$3=JN$3+J?$3OJ`$3lJ;$3WJH$
Winterfin Warrior|F3,JC&2GJb&3:J4%3FJ`%3GJ@%2uJH%3JJ4%2ZJ{%3PJQ%2dJM$2kJ[$3-J3$35JT$2VJP$3KJh$
Wintergarde Blacksmith|F1e6N'
Wintergarde Gryphon|(1o6Y'
Wintergrasp Control Arms|P5@?E$5AB5$6VA*$6U@?$3[Az$3^?:$
Winterhoof Longrunner|F-A/9%
Winterskorn Berserker|F*i)Q(,X-'$,M-'$,U,W$,z,Y$,j,c$
Winterskorn Bonegrinder|F+A)Y%+Z)7$+I)N$+Y)^$+T)L$
Winterskorn Defender|F+[(d*+^(O)+L(Z&+p(T&+f(Z$+j(h$+O(k$
Winterskorn Elder|F,0-$$
Winterskorn Hunter|F*-,p%*T,P$)d,Z$,x*3$+4.L$,$,'$,l*{$+&-Y$,@)Y$
Winterskorn Oracle|F+u,S&+}-2%,[--%,D-#$
Winterskorn Raider|F,Z,z&,5,t%,i,V$+t,c$+_,d$,t,m$,I-4$,/,k$,(-%$
Winterskorn Rune-Caster|F,@,X',#-3&+w,S%,c-*%
Winterskorn Rune-Seer|F,D,Z',b-+'+u,S%+}-5%+q,n$,E,l$
Winterskorn Scout|F-o'U%
Winterskorn Shield-Maiden|F,Q,T&,9,v&,},k%,d,n%,s,v%+x,T$,z,Z$,0,k$,(-%$,N-'$,Q,v$+r-'$,s-,$,`,{$,i,W$
Winterskorn Skald|F+J)c%+C)N$*s)e$+@)q$+b)R$
Winterskorn Spearman|F+@)0&*{)^$+n)M$+9)l$+7)?$+4)H$+f)w$+<)u$+8)a$
Winterskorn Tribesman|F,C,g&,N,h%,q,^%,Y,d%,n-+%,-,R%,j,r%,@-,%,e,b$
Winterskorn Warrior|F,1-%&,$,t&+r,g%,C-%%,m,c%,z-&%,T,u%,1,V$,#-3$,s,m$,?,Z$,`-*$,7,g$+n,v$,`,l$,D,l$+s-&$
Winterskorn Woodsman|F,}-3&-&,e&-%,z%,k-'$+m,c$,o,N$,Q-.$
Winterskorn Worg|(*,,q%+%-Y$,E,n$)e,U$+4.M$,z*3$*T,N$,%,+$,?)Z$,k*{$
Withered Argent Footman|A5k/q%5i/:%6</?$6G/Z$6G/p$670)$5X/A$6:/h$5X/5$6P/i$5{/K$6*/q$5s/T$6N/L$6%/)$6*/Y$64/7$5k/+$5s.x$6)0%$5t/h$5z0)$6./O$
Withered Troll|A6O4R(6N5%(6P4A&6N4.&6J4`%634L%6T3l%5x4>%6Y3z%6D5$$6@4P$6H4<$6<3a$6)4B$634@$6A4E$6,43$6_4[$6<4;$6V4h$6e4s$6l4^$6=3J$654($
Wolfcult Initiate|F2o,.$
Wooly Mammoth|(7n:4'2pGw&1FG@&2&Hk&3sFL&39IR%0bH%%29Gm%1&H-%2kHC%3'I/%0nH,%0XGQ%1mH/%3cFV%1DG[%3XFF%2&HE%3#H5%3HH=%1qG:%3rFC$1qGQ$2%H}$17GD$1OGd$2#GO$1oGF$1SG7$10GJ$2%GD$
Wooly Rhino Bull|(.-JB$-&Ik$0XIg$-+I'$-KIG$-'J.$-:Ht$-VHY$.HJL$0^IG$-_J[$-RHv$-nHk$-EJ3$-gJK$--I>$-$Hk$0kIT$
Wooly Rhino Calf|(-.J#+,zIv(0bID(-2I((,}Ig'0SIr'-DIc'-eHi'-yJ>'-JI('0HJ;'-aHQ'-FI?'-HJ7'-/J8'-HIP'-/I@'0FIu'-0Ie'-^JK'-5JR'-,Hx&0cI6&0PId&0SIB&-GJQ&,}J(%0VIQ%0gI`%-PJk%--J,$-NJL$-HJw$-EJm$
Wooly Rhino Matriarch|(-&J'%-1Ij$-OJz$-EIM$0kIT$-II>$-DIg$0NIr$0eI5$-dHo$0JIf$0GJ9$-HI,$-GJ8$-7J@$-#Ig$-4I,$-[JR$0GIy$.$JC$-.Ix$0WIg$0`IG$-1I;$-GJN$,{Is$-^HQ$-5JQ$0TID$-,Hv$
Wounded Dalaran Protector|F7v:d$
Wounded Dalaran Serpent|(7v:d$
Wounded Dalaran Shield Guard|F7v:e$
Wounded Dalaran Watcher|F7v:e$
Wounded Fordragon Soldier|F48<[(
Wounded Skirmisher|F3/05&2n0?&2^0Q%2n0R%3$0C$2{0R$3%0$$35/w$3;0.$
Wounded Westfall Infantry|F2r0R&2p0B%2Y0P$3-0:$300.$
Wracked Prisoner|F>3>=(>2>P'={>b&>$>D%=w>S$
Wrathstrike Gargoyle|A:#:4%:W:W$;2:/$9t9h$;?9s$:V:H$:J9h$
Wyrm Reanimator|F<l:e(=a;2(<r;8(=%:x'<x:{%
Wyrmcaller Vile|A/<.B$
Wyrmrest Guardian|.1D9h'1B9;%1$9H%1s9M$1*99$1D9L$0f9+$2&9?$189F$
Wyrmrest Protector|.1X9F'1J9D'1@9O&1C9,%1>9Z%149B%1B96%1(9D$
Wyrmrest Temple Drake|.1[9J(1:9>'1A9L'1P9d'1B9_&1N9F$1(9*$1v9g$1)9S$1^94$1{9B$0}9E$
Yamuna|F7Z.M$
Yanis the Mystic|F**+'$
Yara|F9y-9$
Ymirheim Chosen Warrior|F:S=T&;J>N&;,=F%:p=T%;C=Y%;^>+%;c=Z%:_=g%;S=W%:U=H$:O=d$;v=z$;Q>X$;[>D$;j=O$:y=?$:P=q$;D>[$;#=W$:n=F$:[=?$;_=D$;T=y$;p>Q$
Ymirheim Defender|F<%=N)<<=h'<2=C%;t=?$<&=0$:X=j$;j=-$
Ymirheim Spear Gun|P;N>Q&;B=_&;a=e&;X>.%:`=k$;O=j$;p>R$;)=E$:K=X$:m=T$;0=`$;K=x$;w=z$;z>:$
Ymirjar Element Shaper|F;5>^&:N=g%:L=O%;S=W%;5=K%;@>P$;^>=$:Z=@$;`=_$:x=P$;(=L$:x=?$;F=y$;Q>M$;b>Q$;M>g$;i>B$
Ysera|0/<8e$
Yulda the Stormspeaker|F;s8{$
Zeev Fizzlespark|F:o4)$
Zend'li Venomtusk|F/;J+$
Ziggurat Defender|A0HCG&0kBq&0aCD%0wC=%0XC:$0UCK$1+CD$0^C'$0VBr$0jC:$0LBp$
Zim'Torga Defender|77d.0)7O.g&7e.J%7G.W%7n.7$7E.I$
Zim'Torga Guardian|G7Y.[%7`.:%
Zivlix's Destruction Machine|P4Z:4$
Zul'Drak Bat|(7t1U(882&&8;1l%8X0@%7b1N%9N0Z%8U2#%8{0M%9,08$9)+w$9l1($9o+<$9>0a$:H*a$8G0:$8e0M$9[0M$9`0b$9e09$:M*}$8^1n$8+1J$:Z,W$;?,X$:X,s$;7,@$8V0_$;/,U$8:1_$8E0Z$9i+K$;P+x$8o2*$7t1g$8d0_$8B0K$8m+d$8A0m$:;,^$9.1Y$:{,p$9<,0$9j0r$9r++$9>0?$9A0R$8I1l$:3+1$:e*j$8=1L$9P0?$9}+I$:m,X$8,1X$910^$7`1l$:8*f$8s0<$
Zul'drak Sentinel|97I0I$573r$
]==]

