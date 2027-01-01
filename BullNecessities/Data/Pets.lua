-- Every beast that a hunter can tame, for Moo's Zoo. Made by data/pets.py from AzerothCore's database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0).

local _, BN = ...

-- nobody else needs it, so nobody else has to keep it in mind
if select(2, UnitClass("player")) ~= "HUNTER" then
  return
end

-- what the letters for the looks mean, a to z and then A, B, ...
BN.PET_LOOKS = { "white", "black", "brown", "grey", "red", "blue", "green", "yellow", "orange", "purple", "pink", "golden", "silver", "beige", "turquoise", "bronze", "ghostly", "bone spider", "dire wolf", "eagle", "giant spider", "jormungar", "lion", "lioness", "lynx", "owl", "parrot", "sabre cat", "tarantula", "worg" }

-- A family: #its number, name, icon, tree (0 Ferocity, 1 Tenacity, 2 Cunning), whether it's exotic, the spell that only this family has, and what it eats, a bit for each. Below it its beasts: number, name, lowest
-- and highest level, rank as in Creatures.lua, looks, who can't attack it (A Alliance, H Horde), minutes until a rare one comes back, and its places: number of the zone (P: only in a phase of it) with the groups
-- like in Creatures.lua, or D and the map of a dungeon with how many are in there.
BN.PETS = [==[
#24|Bat|Ability_Hunter_Pet_Bat|2|0|53568|49
4425|Blind Hunter|27|27|2|a||1440|D47!1
3868|Blood Seeker|20|20|1|||0|D33!1
11368|Bloodseeker Bat|60|60|0|c||0|D309!53
23959|Darkclaw Bat|70|71|0|c||0|491!.+/N(-v/4(-m/O'-m.o'.&/<'.0/*'.H/6&-u.h&.A/L&.3/c&-j/D&-d/-&.^/_%.?/e%.>/S%-V/$%-h/>%.t/l$.O/s$.J/y$.E/m$.J/^$.9/[$.N/i$-Y/$$-}/0$.`/t$.`/l$.j/}$.p/s$
26622|Drakkari Bat|75|76|0|||0|D600!7
1512|Duskbat|1|2|0|c||0|20!Sm<A&TN==&Su<G%T@='%TK=-%S}<h$Ss<Q$T$<A$TV=<$Se<s$T%=9$S}<P$TE=A$T2=B$Sl<m$Se=1$U.<r$T,<R$T7<[$Ty<T$U&<W$U.<g$Tz<d$T{<w$Tn<y$TY=.$T`=($Td=0$Sv=*$T$=1$T/=4$T7=3$T$<}$
1553|Greater Duskbat|6|7|0|c||0|20!V58t&U9;'&U%;U%Uc;5%U+8?%V[8Q%U[:v%Uq8l%U1;>%U;8H%TD:&%Ue8g%TP9k%U.9G%VN;T$Uj:P$UD8L$VC8u$Tq:E$Tn:X$Ur;^$Ub:@$VC8T$UO8?$U+8Q$UI;j$Us<8$V3<($V6</$UT;-$Vr8p$V#8`$V18a$Tj:w$Ua:U$V#8o$U^8Y$V891$U88c$VM8Y$V?;^$V1;N$VZ8m$VC8l$VF9#$Uz<-$Vj8x$V^9,$Vl8`$VZ<-$Vc8b$TY8C$UA;S$U2;i$V[;}$Ui;g$V>;M$VB97$U:8U$Tt;*$
4539|Greater Kraul Bat|26|26|1|||0|D47!6
16174|Greater Shadowbat|71|71|1|||0|D532!4
4538|Kraul Bat|26|26|1|||0|D47!13
16355|Lesser Scourgebat|16|18|0|c||0|463!GX:V%G>:S%G7:X%G79q%GO:Q$GH:^$G;:e$G%:2$Fi9n$Fo9r$G%9m$G)9z$Fn9{$G,:($Fy:($G=:*$GH9w$Ga:X$GL:y$GF:o$G5:}$
1513|Mangy Duskbat|3|4|0|c||0|20!Tm<0%T;<H%U,<5$T[<2$T{<*$TI<3$T[<)$Ts<G$Ta<J$T^<B$Tv<8$Ty<B$U*<G$T^<U$TA<S$TF<F$TS<D$To<O$U&<T$
16353|Mistbat|9|10|0|c||0|463!JP9/&J.8l%JU8y%Jk8R%Iw9%$J@7f$J.7P$J87X$J'7l$JY9A$Jb9F$J:9M$J8:K$J1:t$Is:n$Ip;$$K$;a$JY;a$J1;X$Ip;g$If:B$J4:?$Ia;&$IW;B$IO;C$I[;R$
8602|Monstrous Plaguebat|56|58|0|j||0|23!W1/}%W,/^%Vg,I%V^.W%X.,:%WB)h$Vb+y$Wv+/$VV,G$V},H$W^+N$X/0#$Vz*G$X0/r$WQ+N$Va->$Wh+$$Vx.G$Vj.I$W7,j$WN)n$W0-%$W?+-$Vi,;$X>,%$W},^$W_*h$W&+9$WC*^$W`+9$W?+I$V9+:$W1,R$V^*7$VB+N$Vh.o$W5)o$XB/m$X#,J$X=+g$W}0%$Vt-)$W)._$Vx.b$V,*_$Wi/y$W'/n$WH+{$Wk,M$Wo,[$Wh,r$VX*w$
8601|Noxious Plaguebat|54|56|0|||0|23!V&,6%U>,W%U8*F%U,*}%U/-)%Tz*Z%Ub*H%TR)O$T_)6$UK)y$U<*N$U@*$$Uw,%$V+,#$Uk+t$U4,<$UH,e$U:*.$U#-%$Up,W$V/,8$U%,^$Uc,C$UR,e$UI+=$Tr,c$U:,e$U.,h$UQ+'$UI*i$U^+F$UH)a$U3,Q$U`*T$Uh*'$Ul*?$UG,=$UG,L$U:*b$U;+u$Ul+N$U}+o$U2*j$UP+g$Uw+h$UB+F$U6+7$UL+N$Tq-2$Th*x$U0,t$TV*T$UY+a$TN*1$
8600|Plaguebat|53|55|0|j||0|23!T1+w%T)08%T.,<%T^.y%Sv,R%Si-L%T=0J$T+/y$Sb*3$S@/A$SX+#$T(0G$Sn0&$U//-$SQ+I$S`)y$SI+C$Tb03$ST,u$Su+z$SM+<$T/0V$S>-4$Sw05$Sz*R$S%/H$S=/1$R{/6$T<,($Tb-#$TX-($U..`$T5,0$Sk.V$Tk.b$S[.G$S[.V$S^.6$Sk.E$T{0,$Sx/s$TF0+$S^-{$SV/D$TA-L$SR-D$T8.J$T_./$St,*$SV.O$T9/{$To.r$U</c$Td.t$Tx/I$T_/'$T@06$U10B$T7+r$U+/e$
10357|Ressan the Needler|11|11|4|a||5|20!T1;H$
16173|Shadowbat|69|70|1|||0|D532!13
4861|Shrike Bat|37|38|1|||0|D70!7
1554|Vampiric Duskbat|8|9|0|j||0|20!Ut78&TV;6%TO:a%Sz6m%T96U%Tp;Q%V;6@%W'7b$Vx8M$W78I$W&7L$WA7-$W?7V$Tm:Y$T4;E$Uw7i$TX6^$S^6o$SV6G$V07@$Uk64$W%8:$Vy7{$TP;V$TY:m$Ti;3$U176$T<6C$Vi7k$Vp7O$TA7W$UQ62$V{7l$W'7s$WQ8.$W77)$T-;<$T:;,$TT;*$Tx7V$Tx7m$V,5?$W/7G$W87c$W@7{$T3;&$T%;1$TI6[$Sm7F$Vg7X$Tu7B$Sk6n$V;5R$W@7i$W.82$W.7{$W'8Q$Vl8^$Te;V$T`:}$
16354|Vampiric Mistbat|13|15|0|c||0|463!H:9K&H;8u&HM8t&IW76%I76o%Ib6S%Iq6S%I>6g%H,;_%H99+%Iq9N$Iv6Z$Ia6d$IW6^$IY6M$Ix6I$IW6?$I56^$I&6r$IF6y$I:<B$I=<1$H:<G$I9<'$I4;r$I.;U$I);O$I4;N$Hs;R$Hx;C$I=;$$I$:v$I%:d$Hs:n$I6:u$I-:n$I.:U$I7:A$I#;<$Ho;K$H&;o$H1;j$H);L$H>;G$H3;R$H8;_$Hm:c$Hx:}$I&9l$HT9S$H08y$G{93$H(8b$G{8I$H)8C$Hi9$$H_9-$H69=$H<81$Hm9.$
3866|Vile Bat|20|20|1|j||0|D33!1
28233|Zul'Drak Bat|75|76|0|a||0|496!7s1V'9$0M%8U0A%9N0V%7d1K%8;1m%852)%9r++$9o+<$9.1Y$9e09$9<,0$9i+K$9)+w$;?,X$:e*j$;P+x$9}+I$:H*a$:8*f$:3+1$8m+d$8A0m$;/,U$:X,s$:;,^$;7,@$8o2*$:Z,W$:{,p$8d0_$:m,X$8B0K$9>0?$9,08$9`0b$9j0r$8E0Z$8G0:$8s0<$9P0?$9[0M$9A0R$9>0a$910^$8e0M$8V0_$:M*}$7`1k$8>1}$8Z2#$8=1L$7x1N$7t1g$8+1J$8I1l$8,1X$8^1n$8:1_$8Q2$$~495!9l1($
#4|Bear|Ability_Hunter_Pet_Bear|1|0|53533|63
8956|Angerclaw Bear|47|48|0|c||0|182!Q?90&R5;r%Rp;5%Ri;4%QR;=$Q8;5$Q#9H$Q[;E$Qh;O$Qn;E$QB;+$Qo;6$R,:[$RD;*$Q996$Q_9L$Qd9W$Q^9a$Rx<S$QN;3$Rb;$$RG:e$RO:l$R4:f$Rs;&$QC:f$Q;:l$R_:n$Rm:z$Q^;3$RV;q$S0;p$R<<'$RC;}$S0<1$QR9D$QT:S$QL:X$Ri;<$RT;+$
8957|Angerclaw Grizzly|51|52|0|c||0|182!YE:A&X29J$Y>8R$XC9O$XM9T$X(9F$Wd9v$Wd9h$Ws9F$XR9L$X09^$Y%:0$Y,:;$Y&9z$Y,9o$YP9N$YX9X$Z(9L$Xo98$Xv8g$XZ8C$X[8,$Y%8K$Xv8T$Y>8:$Y18m$YL:6$YA:O$YK:S$Wk9M$X79U$Wt9y$X)9g$Yc9P$
8958|Angerclaw Mauler|49|50|0|c||0|182!S`;I(Uy<B&V)<L&Sr;`&Uq<H%WG<8%S[;U%Y#:R$Vq:[$Xm;E$Y*;,$Sr;J$Ss;B$TF;k$Uo<?$W4<.$Sz;f$X,;p$X6;v$X[;$$VV:m$Uq<7$V6<G$U1<3$Ta<H$Sv;R$SJ;>$SH;N$
26482|Arctic Grizzly|72|73|0|a||0|488!3>;m%1c<Y%3H<(%2@=S%1*<R%3v68$3T4{$3T6T$3^4S$/J6a$/76c$4&6($4864$3t6P$0+6Z$/I7$$1(=k$0279$/v6j$/s7Y$2p<<$0^7T$0e78$18=-$1:<{$0o7B$4#;Y$3i;i$10=R$1+>%$/g7%$1><g$1&<n$1V<A$2:=X$1g=_$1f=F$1T=M$1[=U$1d=.$1W='$17<S$1}<X$
3809|Ashenvale Bear|21|22|0|c||0|43!Mz;(&LP<2&JK7b%M4;=%Nr:T%OC<A%Mo:9%LK<=$M+;H$MK;K$Mn9X$M<;=$N{:C$L}<A$M%<($M&;1$L@<l$K{<a$Mi9i$N39o$ME;f$La:u$L}<Y$Lj<K$M,;q$Lr<?$JZ7s$Lw<S$My;J$Lv;h$M+;y$LW;T$M9;k$ON<Z$Ly;O$L/;w$Lm;W$L%<+$Mg:F$N6:e$K97m$L/<o$LO;P$L-<P$Lr;>$My:t$O0=N$Mi:T$N=:E$LM<&$Ob<Q$O/<5$M5<_$Mz9e$O/;=$L`<@$KB8D$N{;j$OA=^$O*;x$~11!J67r$
14280|Big Samras|27|27|4|b||720|24!Mg3P$
1130|Bjarn|12|12|4|a||120|27!>U5[$>U4`$>U5-$>T6&$
1129|Black Bear|6|7|0|b||0|27!Bm4;$
1189|Black Bear Patriarch|16|17|0|b||0|35!@'-=%@3-%%@?,{%@I,u$?x,w$@E-;$@,,_$@-,R$?z,c$?x,n$@N-T$@T-i$@g-W$@Q-_$>{/`$@W.&$@r-x$@z.%$@j.%$
17345|Brown Bear|9|10|0|c||0|476!,Y*J%-B)O%-G*D%,9*3$,>){$,Q)x$,R*L$,=*Q$,X)r$,z)M$-3)Q$-=)G$-*)X$-5)a$-;)g$-;)v$-?*)$-J*.$-S*:$,z*^$-<*P$
17661|Deathclaw|17|17|0|c||0|476!0#,c$
6788|Den Mother|18|19|0|f||0|42!YJ<h$
1815|Diseased Black Bear|51|52|0|b||0|22!SN4a%SQ4x$S:4p$SH5&$T,5O$SS5>$S95'$S04z$SV5X$S}5X$T>5B$SK4q$SV5u$S(5($T%5G$T358$Sc5`$T15l$Sk5}$T45Z$S85G$SH5G$T,5b$SH57$Sl58$Su5O$
1816|Diseased Grizzly|55|56|0|c||0|22!Tc1A%TJ2P%Ti1Z%To18$SH2`$T71L$T^12$Sn2`$T<2H$TU3&$Sc2F$TC2,$SS2T$T42,$Tq2i$T-1N$T#1C$TS1c$TD2o$Ti1w$T23-$T92P$T91A$TF2<$TD1w$TR1l$T+19$T<1S$So2J$SR2E$Sc2z$So3)$SZ2<$TU2+$T<2e$SA2g$TO1P$U$1J$T`2z$TN2/$
3810|Elder Ashenvale Bear|25|26|0|c||0|43!M%8S%NB70%N=7U%N57B%MD86%Lp8#%Lr8g$Lf8[$NY6p$Nb6m$Lk8U$Lp8^$N>7i$Me89$MW8<$MF8>$M#8d$N?7;$NH7)$NQ6}$NU6g$N.6x$N76n$LM8Z$M580$M)7X$Lx7}$N+7&$M28&$Mh8C$Mw8B$Mn77$M$7i$L@8L$M=7P$MX7H$
1186|Elder Black Bear|11|12|0|b||0|35!@d0%&Af09$AW0C$Af0P$AS0N$?S/J$>R/M$@S/R$@y0j$@X/m$A#0<$>A11$@30V$?L09$>F/S$>81%$@D0c$?C/_$?Q/e$@30A$@U/e$@j0N$
17348|Elder Brown Bear|15|16|0|c||0|476!0V+V$0B+V$0K+g$0>,8$/u,e$05,0$0-,&$/n+k$/[+v$/4,[$/8,t$/0-4$.o-#$/),s$.h,m$.v,L$.z,8$/9,0$.9,'$.H,C$.1,($.T,H$
2356|Elder Gray Bear|25|26|0|f||0|24!MV33%N>8i%L48^%M}4.%M%3q%Lf7d%Mh3B%L44i%M(9'%No4y%M-45$M<3T$N+8s$L/4@$My3k$N$3w$Ln4:$N68_$M#43$LJ8.$L[7v$L;80$Mk3R$N03[$Lf85$M.5X$N&3X$Lt3g$Ls9#$L68T$M^3=$NG5&$M#8v$L:8@$L{4j$LE4s$LH4c$Nk4_$MD5X$M#4S$L.4R$Mz8u$N84D$LX4/$M27r$M,7k$N#3H$Lr82$L`9/$M+8($LJ50$M55`$M<5G$N344$NY4w$L47u$Lg8U$Lm8`$Lx7k$NP4R$~15!O:8a$Oq8S$Nu8^$O58T$O[8<$O18I$Ny8E$P08T$OH8l$O#8U$O<8o$Ns9>$OZ8o$~26!On/c$
7445|Elder Shardtooth|57|58|0|a||0|281!^c19%^R10%[+0a%VY1?$^m0r$^t19$_(0w$_/12$[y1=$^/1L$[s13$[O0i$^b1F$^r1A$_(1I$^P1D$[41_$^t0x$^B1&$^u1($^&2($WA0I$V10m$WC0=$[J0t$[70J$^e1+$Zj0Q$^d0q$^?0v$[q0`$[v0p$[N1$$[U1.$^%1%$[F0L$[;1.$Vq0g$[i1n$^01j$[V1n$[F1Y$
1778|Ferocious Grizzled Bear|11|12|0|c||0|21!R0<B%Pa;}%P1;}%P;;X%Q0<L%Om<V$Oh<j$R[<9$RV<%$O^<f$O[<p$P$<g$Ox<n$R=<+$RE<6$RJ;{$Ql<k$R3<0$Qb<Y$R(;u$R6;s$Qa<<$Qv<E$R5<J$Qz<3$R<<#$PQ<)$P?<-$PE<$$Ps<.$Q0<=$Pe;[$PZ;e$P)<O$
3811|Giant Ashenvale Bear|29|30|0|c||0|43!Nb49$NO57$N^5<$
1797|Giant Grizzled Bear|12|13|0|c||0|21!RC=a%R?=4%NH<*%O0;w%R(=e$R6=u$Rb=K$R;<u$RF=r$RG<l$RN<c$RV=D$RO=J$RJ=Y$RR=V$RK=B$R@<O$RT>#$R?<Z$R6=&$R@=&$R'=+$O_;M$NI;G$N8;V$NW;O$N.;M$Nt;p$O^;k$O=;[$OM;y$OM;h$NI;k$OD;{$OU;z$N2<6$Nk;y$NL;x$N9<.$NX;e$Ny;i$
2351|Gray Bear|21|22|0|f||0|24!NG60&M#9Q%M[8x%Ni5@%Mz5b%O^5N$Lg9A$MV9D$MP96$Mf9-$Mp8x$MR9Z$M09Y$OM5W$OW5+$OJ5/$O65:$O:6,$O^67$OC6B$O56=$NH59$NW57$MK9h$Mr5M$M:8S$N+5=$NI5N$Nf6,$N35z$My5w$N-5N$NA5X$M}5F$N=5t$N}58$N,6($M996$Oj5W$~15!OZ6G$
1188|Grizzled Black Bear|13|14|0|b||0|35!>N-<%?c-?$>+-b$?[,k$>b,Q$?H,c$?V,a$?F,p$>C.'$>G-M$>>-K$>J-W$>[-P$>a.)$@%-f$?u-J$?l-N$@(-K$>y/:$?*/5$?&/J$>k/J$
17347|Grizzled Brown Bear|12|13|0|c||0|476!-^+p%.e*b%.n+9%-C*}$-N+#$-d*i$-++*$->+1$-1+G$-F+D$-/+R$-U+<$,t+8$,j+D$,i+Q$,I+L$,B+Y$,A+j$,?,($,5,A$,8,S$,J,l$,W+f$,k,*$,^,5$,H,Y$,`,a$-&,($-;,7$-I,,$-R,8$.&+h$-k+C$-v*l$.'*L$.1*N$.8*,$.D*A$.U*+$.[*Y$.S*W$.$*s$.k*s$.{*b$/#+*$
5272|Grizzled Ironfur Bear|44|45|0|f||0|121!7j?d%8*?d%97BW$9UBy$9EBv$7R?E$9`C)$7H?[$7m@&$8$?{$7P?Y$7{?t$7E?O$7a?[$9.Ay$94B0$9^C;$9HB+$9NB5$9LBp$9NC0$82>y$9*A@$7r?;$7d?H$9RCU$9HCE$9)AP$9;BB$9'A[$
2165|Grizzled Thistle Bear|16|17|0|c||0|42!T.>m%T+=z$Ti>p$T$?:$T$?C$T<>s$Sy?1$UC?7$UP?*$T2>x$T$>y$T+?&$Td?($TI?>$T5?1$T,>c$T<?A$Sy>B$
27131|Grizzly Bear|73|74|0|c||0|490!1T1*)151/'3n.#%3B-`%3E.0%2j1T%1g0}%1?1'%3-,q$35,f$4?-Q$3F-I$2z,o$3w-^$3y-z$3y-o$3+,Z$41-r$41-T$3=,w$4)-R$36-+$3d-M$3W-1$3W-c$3+,d$2i0h$4<.$$3+-&$4,-`$1C.O$3W-R$2h.T$1+/H$12.o$1</#$12/#$0r/'$0}.r$1..f$1@.d$1[.R$1S.c$3K-y$1A.l$0q/J$0k/A$0M/J$10/0$0s/9$0c/0$1(/2$11/B$/m/l$0$/h$2a0m$250m$2J0s$3.0m$2j1g$
1196|Ice Claw Bear|7|8|0|f||0|27!>-6x%?z8&%A@7=$A=7_$@p8/$A38C$A48W$A&8[$@W8h$@H8{$@g90$?b9q$?^9`$>m9s$>r9k$>i9b$>w9O$?09O$?W9L$?V9T$@#9O$@&9C$@09@$@*95$@69+$?Y8t$?49;$?C8u$>L91$?v87$?^8G$@`8O$@/80$@:7{$>66R$?#6E$>M6F$?}5T$?25/$>d4t$>>56$>I4A$?>4.$?R2z$?N27$
29319|Icepaw Bear|76|77|0|a||0|496!6u,#%6c+y$64,.$9;.S$6C+m$6W+z$6M+o$6D,/$6h,e$65,Z$6_,u$6q,O$6o,7$6_,M$6_,'$6+,R$6B,G$6,,F$6=,f$9=.@$9K.J$
26706|Infected Grizzly Bear|74|74|0|c||0|490!3p.x%4&./%48.I$3r.0$3x.G$4?.=$4D.R$4&/($47.+$3j.>$
5268|Ironfur Bear|41|42|0|f||0|121!:e<^%8OB&%:Y;h$:G>;$:'=`$:u=q$;$?T$9c=r$9_=[$:l<7$;/?>$9t@#$9g=A$:Y<.$:5=#$9z=+$9d=H$:;?$$:u<Q$:c<A$:i<+$:c=+$:K=,$:J<{$:g=V$:^=?$:H?I$:1?F$:5?g$9{?a$:#?t$7aAB$7sB3$9r?Q$:C=l$:f>/$:}>K$:k>a$:R>H$7sAI$9j<K$9h<Y$9z<J$9g<k$9{<>$:V<k$:0<P$:%??$:@?Q$7nAx$9g=g$8ZAq$8oB^$:)?-$8-B%$7yAk$8cBK$9r?r$9_?K$9f?4$
5274|Ironfur Patriarch|48|49|0|f||0|121!=JE=%<*CW%;?CZ%<^Dx$<xDf$<JD7$>8D`$<YD-$<XDF$<sD[$>PDy$<(Cb$<gEp$<vEU$=;ED$<YE.$<NDA$<OEZ$=-D{$:pCj$;_Ca$;`CL$;sCY$<CD;$>9Dm$
1961|Mangeclaw|11|11|0|a||0|27!@O2L$
14344|Mongress|50|50|4|c||2280|182!RW;i$
1225|Ol' Sooty|20|20|0|b||0|35!>k/L$
5352|Old Grizzlegut|43|43|4|b||165|121!7zAc$
12432|Old Vicejaw|14|14|4|c||720|21!O[;a$
24633|Rabid Brown Bear|70|71|0|c||0|491!'8.T%'F.a%'D.v$'G/6$'M/)$'?/)$'@.h$'..N$&x.t$'%.l$'0.Y$&p.z$&r.k$&e.q$'-.e$
26643|Rabid Grizzly|68|72|0|a||0|488!23=v%1n>-%4n5J$4m5a$4;53$0a4N$4;5%$0o4T$1#4h$1r4?$0r4C$2/4A$4e5@$415?$1q>X$1y>&$1^>T$1Y>s$1_>D$1o>N$2<=o$2&=s$1_>f$1j?&$2/>#$
7446|Rabid Shardtooth|59|60|0|f||0|281!U+1?%UJ/Y%U71L$UJ1^$U01U$UD/T$U:/[$UB1S$U010$UQ1Q$U61[$U01d$U:1:$Tx0h$U'1&$U/0{$U'1F$Tk19$Tg0=$
29994|Shardtooth|79|79|0|a|H|0|495!=K03$
7444|Shardtooth Bear|53|54|0|a||0|281!XP3=%YI2p%YP6x%YL5r$XX3F$XM3g$XW3v$Xk3K$XG6}$Y-3m$Z24N$Ya2$$Yg4w$Z)3E$Yj4U$YQ5.$Y^5/$X{43$Yi3V$Yi2?$Yr4_$Y^4+$YM6c$Xn3z$Yw3N$YT2W$Xp61$YN58$YP6<$Z/3=$Z(3n$
7443|Shardtooth Mauler|55|56|0|a||0|281!Xd0M%YW1b%Z@/:%Y/1*%Y@1K%X:/2$X[2*$X#/B$WQ/3$XW19$Zu/C$X<0Z$Wo/h$XT1M$X@0G$X^0v$Xf0x$ZC2Y$XU1B$W^/S$X:/d$WJ/[$X2/b$X=0M$Y41@$Xe10$ZK0,$YP1U$ZB/F$X12/$[401$Xq1A$XQ0R$ZR/R$Y+0s$XU1c$YX1m$X:2$$[:/i$ZY/n$Y%1&$[&0#$ZN0E$Zv1Q$ZY1`$Xo0_$Z:0O$Z/1&$ZO0^$Zt03$
2163|Thistle Bear|11|12|0|c||0|42!YF?5&Z@>,%Y&=o%[8=M%YY>q%YL>m%ZR>6%Z1>/%Xs>5%Zu=k%[A>@%Zy=q%Zm>#$Xc>>$Z3=y$ZX=o$Z[>'$Xn>'$Z'>($W:>H$Yy>c$W@=o$[I=<$W3>>$Y{>Y$Y<>v$Ys>:$Y3>o$YI=6$Yq>X$WE=e$Xj=q$X}=W$Xt>>$Zz>*$Xg=z$X}>9$X}>b$ZM=r$Vd>&$Z'>;$[A=m$XA>R$[+>B$Z}>9$X8>G$Zo>;$ZM>'$ZC>#$[7=p$[E=[$[9=x$X8>Y$WE>C$X0?;$Y{={$[.>*$YV?($Ya?#$WD>8$
10806|Ursius|56|56|0|a||0|281![P03$
12037|Ursol'lok|31|31|4|b||165|43!NN51$
26644|Ursus Mauler|72|73|0|c||0|490!4T-[&4`-a&4s-b$
2354|Vicious Gray Bear|22|23|0|f||0|D560!68~24!Me62%MA73%MC6v%M;6P$MB6B$L}6B$M44E$N(4r$N*4X$N/4w$MD6V$Mi6B$MT66$MW6N$MK7_$Mi7Z$Ms7o$MW7^$M,7<$N/6k$N%4z$Ms6_$Mw6r$Me76$Mm7,$M_7?$ML6l$Mi5=$MU6q$N16Y$Mx7b$Mv7X$MY6E$N*7X$M[7l$Mz6}$N(76$N:6_$N=6Q$Mn7<$Mv7;$MQ74$
1128|Young Black Bear|5|6|0|b||0|27!>q72%>W7(%>87}%?C6b%Bj44%?H7*$?A70$=j7U$>H8K$>L8X$>D7z$>n93$>k8t$>a9.$>Z8s$?n7>$?f7F$?T77$?:78$?37>$>Q7A$>A7p$>B7h$>I7Y$>P7s$>A7W$?:6S$?46B$
822|Young Forest Bear|8|9|0|c||0|30!396f%4H4}%444-%3;6I$3O:K$3#:9$2P:0$3-9n$3/8E$2X8t$2Y9+$3A88$3N8,$3I7u$388&$2s8/$3&7m$3N7m$3P7B$2u7F$3N7($3G6I$3=60$3T5c$315N$4&54$4J5[$4<5r$4-5u$406L$4@6<$4*6o$4+5?$3I5($3;4z$2u4I$3#4l$3F4`$4V4U$3?40$413z$4?42$3v4)$3D3u$304$$
#26|Bird of Prey|Ability_Hunter_Pet_Owl|2|0|53543|3
32481|Aotona|75|75|2|fA||480|493!6PE2$7gET$6<Fk$70GA$7`G#$7[Fk$
19429|Avian Darkhawk|66|66|1|gz||0|D556!7
21891|Avian Ripper|67|67|0|ez||0|D556!25
21904|Avian Warhawk|68|68|1|jz||0|D556!9
23693|Duskwing Eagle|69|70|0|ct||0|491!(p,P$)0,g$)w,`$*I,k$*3.i$*y(D$*x-@$)4+v$*d,N$)h-.$+#,g$*P)$$+=,6$*z(y$+P-h$+J+U$*s+[$+Z.0$*^+p$)#+-$*e)F$+#.&$
27244|Emerald Skytalon|73|74|0|gz||0|488!/48V%/;8^%/H8e%/M8C$/=8l$/.9*$/D9/$.{8j$.u8s$/K8o$
24747|Fjord Hawk|68|70|0|c||0|491!(N'o))?'r'(r(K&'i),&'V(n&)['v%).(9%(P(=%(D(Y%(e(y%'p(c%($).%(8(o%(U)1%(m(x%(}'[$(C'Y$)((2$(o(9$'U(f$
24787|Fjord Hawk Matriarch|71|71|0|t||0|491!(_'+$(f'1$(y'6$(+'A$(C'7$(<'D$
29044|Goretalon Matriarch|78|78|0|at||0|493!9}Ds$
28004|Goretalon Roc|75|76|0|ct||0|493!9jE5':#E@%9kDz%9kE)%9XDm%:#ES%9^Dz%9SEW$9^ET$9FDl$9`EI$9XE/$9ME-$9CD_$9PD{$9dDp$9sEB$9aEA$
17129|Greater Windroc|66|67|0|cz||0|477!1nft&0cg4%1Kfi%1'f3$11fA$1lfk$2,fD$0Yg.$0bg($
18257|Gutripper|67|67|1|bz||0|477!2)fm$
26369|Imperial Eagle|72|73|0|t||0|490!1c.q&0y/D&2i.u&3@.b&31/$%2;.h%1T.v%2'.{%3G/)%2+/)%3)-7%0b/U%280^%0y03%0Y/m%0l/f%22-;$2h-+$1$.z$0X.}$29--$2X-($2_-#$3w/$$0i.k$3d/.$3D.q$2&.c$2g-;$1m.n$1`.}$2;.p$0v//$1i/`$2o.y$2z.{$2>.y$0[/M$3).s$2y.n$2'.q$2z-&$14/9$1e0.$1H/Y$1`/e$1e/l$1a/T$1^/p$1o0;$1d0>$2/0P$1z0K$2*0t$2#0k$1/0=$0}/h$0a/h$0v/w$0w01$
7099|Ironbeak Hunter|50|51|0|dz||0|182!WT:6$Sr;X$W'<%$W.:U$Sg;a$SN;=$Y&:K$Xq;;$TW<4$V5<G$U?;n$Tw;q$Vg<9$TU;t$Y,:m$UF<B$Tj<B$Tv<I$S2;?$
7097|Ironbeak Owl|48|49|0|dz||0|182!Qu;D$Rp<O$S:</$Qu;h$Ps9F$Qh;D$Q7;($QW9q$Q`9D$RD:o$Rf:}$QK:8$Qt:_$Qn:D$
7098|Ironbeak Screecher|52|53|0|dz||0|182!Wu9E$X_8J$XJ9J$Wn9r$X89V$XF88$Y'9:$Y%:<$YX9S$Y$9p$YP9z$Xj84$Y&8K$
17035|Kaliri Matriarch|63|63|0|cz||0|465!0^XK$0<X8$0eXf$0tX[$0uXe$19Xj$
17053|Kaliri Swooper|60|61|0|bz||0|465!0YXM%09X=$0lXe$0rX[$0}X[$0uXo$1:Xi$
17039|Male Kaliri Hatchling|61|61|0|bz||0|465!0iXr$
25817|Oiled Fledgeling|69|69|0|c||0|486!2JG*,2NG5(2XG3(26Fy(2.Fi'2-G.'1PFk'1gFk'1_Fc'2EG2'2'Ft'2=GX'2NGO'2=GA&29G&%
14343|Olm the Wise|52|52|4|az||1440|182!W5:K$Wm9i$XI9A$
18220|Ravenous Windroc|65|66|0|cz||0|477!-TdE&-zd1&-xd^%-td?%-idW%-ncv%-Rd&%-IdH$.@e<$.0e)$.9e.$.Je3$./ds$.#dz$.&dl$-odM$-ed?$-[d6$-md+$.#d#$-sce$-ed($-Pcv$-Ld+$-Ld6$
22265|Shadowwing Owl|66|67|0|dz||0|473!,'UY',#Uk%,0Uj%+zU@%+TUh%,'UM$,'UE$+qUB$+_Ud$+eUi$,*Ub$
21804|Skettis Kaliri|70|70|0|jz||0|478!(JUt%(JUI$(:UQ$)WW@$(9UA$)OWH$(BUQ$)5WH$(MVD$(SV4$(:UI$(ZUc$(eUP$(sUH$(xU`$(mV+$(RUc$(eV*$(LV<$),V,$(JUX$)GV3$(xUA$)UV<$(lUB$)$V^$)1Vl$(9UY$(4Ui$
1997|Strigid Hunter|8|9|0|dz||0|41!fIC@%ejBv$g+B/$f6B8$g=CF$eaC0$f=B1$f?C?$e`C:$g1C3$ePC9$f<BG$
1995|Strigid Owl|5|6|0|dz||0|41!dFA(%d@A#%dLAW%dbA=$e1?K$d,>s$dr?S$e(?C$d5?,$eSB4$drA1$dz?)$d/>z$ds?C$eIB.$dFA;$d*A9$cy@t$ch@l$cv?T$d9@G$d5?K$cw?d$d(?k$db@N$d>@>$e1?o$e9@#$dz?^$e/?^$da@@$d[A4$dZ@{$
1996|Strigid Screecher|7|8|0|dz||0|41!dqC,%e2C2%c_?=%bbA(%bi@I$cJ?R$b_BO$c7Bi$c1Bc$eABq$b_A?$bYA0$eGB[$bs@N$d,C;$bzAq$e3CE$c[?R$bZA8$d$C6$boB0$bc@>$bs@C$bgB7$cRBs$bqBe$bbBY$cnC0$e$C-$e9BM$e,B_$
17128|Windroc|64|65|0|cz||0|477!0E`L%0&a+%0,aT%0Hb)%0&bC%.&`_$/*`c$/+`k$/y`Z$06`s$0.`}$0>`k$/}a5$/_a:$/4a:$.TaD$.Qc0$.Sbj$.RbW$.zbu$.GbP$.Gb_$.Pb8$.gb6$/,b4$/:b*$/1b/$/5aq$/Dau$.^aK$0$a=$/va9$/uaE$0,a3$/naQ$/uaW$0.a`$02ah$0'an$0CaR$08am$0Aaf$0Cap$0@a{$06b($01az$0@b.$0Ib8$/Qc%$/bai$/=bi$/6bs$
7455|Winterspring Owl|54|56|0|az||0|281![,0?%XG1v%Z@0f%ZS/>$Xv1K$XR12$Wi/b$X^0G$Wm/?$X90<$Zm/R$Z,1d$Xo0A$Z@1V$Zm1n$Z?0#$Zp0+$Zs/z$ZK/Q$Yc1S$X,/Q$[./q$Z?0K$ZP0<$Z20A$Zq13$Z61-$Zg1y$Z42n$WL/g$YD1C$Xt1/$Yk0/$Y60o$Z/1M$Zd1C$Z40l$ZW13$ZA2p$Y{10$Ze15$
7456|Winterspring Screecher|57|59|0|az||0|281!Vv0w&VM0x%V[0q%^/1.%V*0w$[w0f$WO0U$_111$[.1I$^}1U$^D1>$[P0c$[Z2%$[w1H$[q1;$Ve1H$Vb0y$W:0p$W[0O$V50E$[{2*$[C1I$[#0M$VE0a$[31>$WA0U$VR0t$W?0y$VX0h$^Y0z$W;0M$^m0{$
#5|Boar|Ability_Hunter_Pet_Boar|1|0|35295|63
4511|Agam'ar|24|25|1|c||0|D47!15
5992|Ashmane Boar|48|49|0|e||0|19!/+/8$.e//$/3.t$/</8$/9.k$
2966|Battleboar|3|4|0|h||0|9!>G<0$>?<'$>7;y$>?;p$>7<0$>.<'$>7;h$>?;`$>E;h$>.;`$>&;h$>&</$>&;y$=x<'$=p;y$=x;p$=g;q$=o;i$=x;`$=o;U$=g;`$=U;q$=L;h$=T;`$=_;h$=_;V$=T;N$=L;V$=D;`$=;;h$=;;U$=3;`$=3;M$=+;U$<};M$=D;M$=;;E$=K;E$=3;=$=+;D$<};<$<};,$=+;4$<v;4$=3;,$=+;%$
345|Bellygrub|24|24|0|c||0|36!4^2r$
2954|Bristleback Battleboar|4|5|0|e||0|9!>/:R%=?:w$=L:u$=q:v$>7;4$>-;*$>&:d$>C:o$>?:Z$>+:I$>&:Q$>1:7$=j:N$
3225|Corrupted Mottled Boar|10|11|0|f||0|4!G[2r$
1125|Crag Boar|5|6|0|f||0|27!?@7&&>l7;&>>6k%>&7*%>)6z%=v7.%=r7C%=j7O%>/8?%>I7P%?>6P%?J6b$?>6^$>c7%$>G6}$>S6Z$>G6[$>770$>:7#$>'6h$>.77$=q7&$=h76$>%7v$>#8%$>78C$>I8=$>K8R$>J8/$>07{$=b7o$>u6U$?$9+$>y97$>b8p$>Y9'$>a8Y$>U8U$>L8d$?+78$>d7O$>h7F$>^71$>V7_$>Z7t$>D7h$>L7x$=v7O$>M78$>46x$>N6u$>16Y$=v6y$>96L$>N6S$?36H$?'67$?969$?06=$>T63$
3099|Dire Mottled Boar|6|7|0|f||0|4!Go08%EL0X%Fq2G%Ew0P%Ga/{%G21F%G91x%Ga0+%G028%E,0_%F^0X$HV0;$F_0@$E:0`$GN/^$Gq2T$G41:$HB2$$Fc0e$HN2,$G>19$G(11$F<0^$DE0_$Fz/d$G#1o$Dt06$H31f$EA0U$G5/k$GC1B$FZ1z$Gz0I$Gl1?$G>1l$G&2#$HC0F$H01P$H00D$GV2>$HC0,$Dn0D$Et07$GP/z$F'0k$Ff2D$Gz28$H70`$G=1^$H-0%$H20i$E/0N$HM0?$Gw1d$FU2=$Ee0@$H10{$Fw2U$H@0f$EU0U$
1127|Elder Crag Boar|7|8|0|f||0|27!@'7+&>`5^%?'42%?53Q%A&79$A:7@$A67S$A27m$@p7t$@m89$@b84$A-8<$@h8L$A*8V$A.8b$@f8_$@l8t$@Q8k$@G8}$@b9+$@J96$@=9A$@B9U$@$9b$?o9g$?b9k$?g9V$>s9c$>}9V$?'9L$?X9S$@&9O$?s9K$@(9<$?Z8v$?E9<$?L8w$?D8y$?295$?380$?Y7h$?f8/$?S8f$@W8K$@R83$@E7O$>W5z$>Q5Z$>H5P$>m5[$>y5O$>y5a$??5?$?85<$?B5/$>}4v$>e4p$>Z52$>f5G$>K58$
3100|Elder Mottled Boar|8|9|0|n||0|4!Fh2Z%Gj2x%F)2f%Hm1}%IL2D%IG1m%J+0h$I.1d$F32j$G12r$I4/f$JS0/$Fd2z$F+2x$Iz0B$Ic1P$G.2h$G+3)$Ij0.$I%1m$Iq/o$I$2n$Hx1c$Fm2r$J&0*$I62{$G62M$Hv/^$Gc3)$GI2`$HL2p$G#30$IX0-$IX16$Fx3'$J@0`$IR1c$J20r$G62Z$Is2N$IM0$$Jd0?$J(0Q$H03$$J70L$IZ1A$Ik2'$It0L$J@/w$I{2-$Ig2m$J)11$GP2o$IV1.$H:2E$Ii2M$Hn0.$Fb2L$Hh06$I?1f$
1192|Elder Mountain Boar|16|17|0|c||0|35!@4-J%@>-0$@6-p$@:-T$@.-C$@<-K$@+-Q$@<-g$@K-b$@.-o$@4-c$@>-x$?n,W$@P-v$@*,j$?p,c$?[,j$@F-u$
157|Goretusk|14|15|0|e||0|39!1D:x%2;=Q$2M<}$1Y=-$2.<j$1t=C$1m=R$1B:j$12:m$1P:w$1I;#$0{<E$1A<L$1P=+$1h<c$0r<P$0T<I$0o<*$0_<A$1c<O$1*<X$0G;4$05<3$0Z<:$06<C$0H;j$0H;O$0%;Q$0Q<A$0P<i$/T=2$0=<y$/>=e$0-=3$.{=@$/e=D$0A=3$05<R$/w=+$0t<;$1)<I$1J<Y$1C<l$/0=e$0*<`$/)=H$/2=L$1b<m$0,;=$0Q;y$0G<J$0N=C$0>;h$
547|Great Goretusk|16|17|0|e||0|36!3c1u%4F2g%4Z2x$4f2j$5z0}$6+0y$690}$5[0p$4r2c$5&2Z$5n1($3J2?$3_2($6#18$3U2/$3G24$3z1j$411g$3f1g$3K1{$3_1M$3G2,$432;$4K2s$4Q2l$3a2^$3g2f$3s1v$~39!/l;J%/Z:1$0H;&$0u:`$/i;x$04;,$/o;5$/m;'$/p:n$/p;f$0{:s$1*;$$/u:N$/m:9$0a:Q$0T;$$
8303|Grunter|50|50|4|f||2520|19!/'/J$/3/k$/;/l$/5/Z$/*/T$/6/N$/,/=$/:/<$/B/0$/C/%$/7.x$/?.p$/7.h$/..n$/5//$/5/D$.u/B$.o/J$
1126|Large Crag Boar|6|7|0|f||0|27!@.7+&?Y6b&?k7,%>e6c%?:8+%?M8%%?T5X%>(6m$@M7A$@m7A$A97<$A27_$>n8Z$>z8@$>v8J$?,85$?08A$?:89$?^7s$?_8&$@@7X$?Y7_$>36P$>U6O$>u6R$?16C$>H6B$?,5M$>{56$?@4<$>}4K$>r4b$>q5)$?@4($
119|Longsnout|10|11|0|f||0|30!33:2$3<:($3;:=$3$:A$2r:7$3&:%$
1191|Mangy Mountain Boar|14|15|0|e||0|35!>J.T%?0-e%?3-x$?<-m$?<-c$>I,R$?S,l$>O,k$>p-^$?(-w$>a-J$>{-S$?*.($?9-O$?3-Y$?[-`$?g-R$?n-`$>S._$?X/W$>o.'$?#/3$>y-y$?>-X$?$/z$>z.6$>m/)$?F/C$>c.k$>q-v$
3098|Mottled Boar|1|2|0|n||0|4!E/1S&EF1m&DW1Z%DE2-%EJ1e%DF1t%EQ2%%E72,%EA1R%EY1n%E81x%E[2$%E01n%E?1d%EG1T%E&1e%Dy1I$DV1m$E71I$E.1@$E.26$ER1s$DM2#$DM24$DV1e$DC2#$DM1l$Dw1R$Di1B$E'1J$Dh1J$DM1d$Dg1R$Dx1Z$EX1e$Ed1c$EP1R$EX1Y$E?1v$E61n$E81Y$E'1^$E.2%$E.1e$E81e$E@2+$EH2-$
1190|Mountain Boar|10|11|0|c||0|35!AM09%@5/e%@N/e%@Z/}%@P/q$A%00$AT0_$?o0=$@F/Z$@R0&$A20f$@80P$@t0L$@U0C$@h/S$@D0=$@E/v$@F/e$@K0)$A)0F$@>/^$@O/^$
16117|Plagued Swine|60|60|0|||0|23!W;0.&WB0N&W>0%%WM0+%W_0=%WW0.$WN0L$WG0V$WF0F$WR06$
390|Porcine Entourage|7|7|0|c||0|30!395l%
330|Princess|9|9|0|h||0|30!385l$
4514|Raging Agam'ar|25|25|1|n||0|D47!15
524|Rockhide Boar|7|8|0|n||0|30!3W6o'3@6W%3A6d%386b%3b6u%3:8?%398$%3O8$%308)%3=7e%3O7j%377:%3(7H%376L$3.6c$3Q6f$3+8I$318@$3C8F$2z8<$3>7y$317t$3&80$2s8*$2f8;$2b82$2W88$3B7Q$3O7N$3U7T$3Y7I$3B7@$3R7<$3K7F$377F$3J74$2q7E$2w7M$2{7>$2y7,$2n79$3(7&$3K7&$3R7,$3Z74$3J6o$3Z7&$326y$3G6_$3@6B$386=$336C$3L6L$3C63$3P65$3I6:$3O6C$3Q6S$3/64$376)$
4512|Rotting Agam'ar|26|26|1|f||0|D47!4
1689|Scarred Crag Boar|9|10|0|n||0|27!>{3L$?=30$?*3*$>r30$>I36$>=3P$>A2x$>Z2o$?D2n$?K2x$?K3($?32<$>m2?$>N2G$>^2;$>p2$$?)2'$?=1S$?Q1V$?@1=$?W1B$?F2E$?W26$?b2:$?v2+$?w27$@L1j$@O1s$@c1p$@e2-$@j26$@w1k$
708|Small Crag Boar|3|3|0|f||0|27!=<:@(=R:9'=S:?&=U:K&=+:V&=59P%=Z:.%=::8%=2:Q%=3:Z%=E:Y%<`:)%=@8u$=T9($=Q9c$=A9W$=U9k$=D9h$=Z9c$=L9r$=G9{$=U9{$=^9q$=`:$$=::)$=;:[$=$:c$=L:I$=L:R$=D:I$=<:J$=U:R$=#:Q$<f:H$<s:_$<s:)$<Z9{$
29996|Snorts|79|79|0|c||0|495!:68%$
113|Stonetusk Boar|5|6|0|n||0|30!2n9Q&309X%2V9E%2s8[%3R8S%2P8x%2a8T%2j8T%3v8?$3t8f$3z8o$3Q8u$2x9Y$3.9M$3'9V$2z9O$2j9D$2r9D$2U94$2c93$3/9?$359G$3>8p$3I9$$2m8q$3C8T$3I8m$2Y8u$2_9%$2T8o$2M9+$2P8h$2I8[$2U8[$2_8g$2j8J$3_8M$3e8B$3j8L$3n8_$
1985|Thistle Boar|2|3|0|n||0|41!fh@-(fa?w&fN@i%fV@6%f`@6%fI?j%f=@j$fU@a$fE@a$f`@W$fE?w$fA@.$fh@F$g(@.$fh@6$fq@&$fh?w$f_?n$fR?j$f`@.$
454|Young Goretusk|12|13|0|h||0|39!2'=S%1R;y%2i;w$2T;N$32;`$3&;E$3'<8$3(<&$2y;=$3P;*$3H;%$3:;6$2,:u$1k:W$2N:d$2A:p$2h:Z$1u:k$24:s$1Y;Q$1e;5$1R;N$2><L$1a;[$1P;<$2K<Z$2h<a$2+<y$2A<l$2==1$2Y=.$2$=<$2j;i$2z;b$2};j$1I;E$1t;v$2E;q$1;;Y$1A;R$1X;b$1B;a$24<Q$
1984|Young Thistle Boar|1|2|0|h||0|41!f,?o&f,@h%f$?f%ea@)%f=@N%ez?{%eY@E%f,@W$f$@L$f$@i$f$@q$ev@j$f3@c$eh@P$em@b$ed@W$ew@6$eg@6$en@<$em?n$
#7|Carrion Bird|Ability_Hunter_Pet_Vulture|0|0|55487|3
5982|Black Slayer|47|48|0|||0|19!/@.l$.c/K$.[/E$/6/5$
18470|Bonelasher|64|65|0|f||0|478!+}Z/%+wZ4%,&ZD%+n[[%+GYw%+yZ'$,1Z4$,%Z;$,/Z?$,'Zh$,.Zm$,8Zw$+C[W$+T[E$+S[W$+[[O$+i[F$+_[`$+g[V$+z[f$+M[N$*-Yd$*&YZ$)vYV$*AYn$*OZ'$+pZt$+lZj$+WZD$+oZL$+QZ0$+KZ($+UY{$+hYa$*vYY$*}Yd$*vYB$*kYa$*dY<$*WY/$*$Y)$
5983|Bonepicker|49|50|0|||0|19!.5/V%.R/a$.d/X$.h0K$
16972|Bonestripper Buzzard|58|59|0|||0|465!1jSL'1xRx&1NSP&1>S{&1vSC%2#S2%2'Rt%2&S%%1KSC%1SSA%1hS-%1[SH%1KS^%1LSc%1TSs%1OSs%12T/%1/T+%2,Rz$2.Ri$2$Ri$24Rp$1YS1$1ZS9$1fS;$1rS<$1YSR$1JSl$1ZSv$1QSx$1JT$$
16973|Bonestripper Vulture|61|62|0|||0|465!3.YJ(3hXs(2tX.&2nX4&2xX7&3/YO&3pY-&3nY'&3oXj&3lX[&4lWr&39YM%3eY,%3cXb%4qWk%2yX)$2iX;$2rXC$3%X2$3/YW$3pXt$3XXe$3XX[$3cXT$3bX^$4aWp$
2830|Buzzard|37|39|0|||0|17!;a.&$:n.>$;M.p$;=.t$:[.p$;g-w$
26174|Carrion Condor|70|71|0|a||0|486!1'C>*13B`)12BQ(1,Aw(1;C>'13CG'1=Bd'0TCT&0yC8&19Bu&1-B&&1VBT%1ZBd%0lB`%1GC2%1TB%%1;CM%14BX%1bBq%0kBQ$0mCW$1DB^$1XB:$1IB($1$B#$0XB^$1%B,$0rC;$
4695|Carrion Horror|35|37|0|c||0|101!BaCe%B^C9%B{CX$BfCJ$B`CQ$B[CH$BuCe$BsCs$BDC2$BmCS$BsCJ$BjCZ$BjC5$
1809|Carrion Vulture|50|52|0|||0|22!T05o$SQ5S$
24172|Daggercap Hawk|5|7|0|||0|491!*<*C()q*K(*2*g'*@*S&)v*b&*=*b%)u*q%*%*:%*6*>$*8*r$*&*x$*:*K$*'*k$)_*y$
428|Dire Condor|18|19|0|e||0|36!3S01$3P0I$3R0@$3K0+$3R0'$3R/s$5$0N$4i0J$5*0Y$4n0>$3j1_$3N1$$3_0I$5A19$551%$5;0h$5A0w$580o$3X0d$4z0?$
21042|Dire Raven|67|68|0|||0|475!=EcC%=uaz$=Val$=bb'$=Wb&$=Hb0$=cb4$=Ub6$=TbI$=LbP$=Ubk$=RcH$=^c;$
26483|Dragonbone Condor|71|72|0|a||0|488!0o9j*0L8<'2K8A'1L8U'0U5>&/k7(&2`<`&2$=/%2(<r%2==,%0>81%/y8o%2I:X%1g<H%/k70%1>:T%2D<=%1F:f%2E=3%2D:L%2Z:,%2i:.%3}8r%1e>[%1a<P$0w<V$1q?H$1e?D$1Z<C$2F<e$2O<k$0M57$1o=d$1j=H$1+=T$0G5.$0G84$0W5T$2w<U$2&=S$29<v$1W<1$1:<o$0g57$0Z5I$2{<>$19:`$2h:;$0G8,$1.=7$1m>I$2$>V$0r<z$1F<F$2>:U$0s9q$13='$2H8J$1n?l$1H8M$
4693|Dread Flyer|36|37|0|f||0|101!CKBS%CKDr$C@DG$C&DE$C`Db$D6D`$D.Do$CCB$$ClDL$C_A}$CkD:$D#B,$CtDb$D>DT$CuAo$C1DE$DKE$$CcD6$DNEJ$CPDb$Fo@W$BxDW$C2B4$CUBE$CkAp$C7DY$DNDf$CfDS$CxCL$CnBx$B_Av$C}DZ$CYBw$ChBT$CuBE$CIB6$BgDE$CXC2$CIB@$BuAy$DYDo$CdB7$CJB`$C;BZ$C,B%$BjB,$CbBO$C#B<$
4694|Dread Ripper|39|40|0|f||0|101!A#B($A(BF$AgB#$ABBG$A1B5$@OBz$AKB5$A@B&$@sF5$@OBa$
4692|Dread Swoop|32|33|0|f||0|101!B_A;&F(A/%C4A2%E'C{%EHCn%E/D<%C:AJ%DxE/$E8Ch$DMD4$C(@U$Bq@O$F_BI$ESCW$C1A^$ARE?$BFA&$Df@_$F5DC$ElCL$DND$$AKEK$C,@k$EoDC$EID($E3D$$B0Co$EeBE$Bz@o$DVCZ$E`D?$EkC1$DFCj$ASDD$B1A1$ApDM$BKAJ$DpB3$E/Cq$EvC;$FCD<$AfDQ$BpA3$DVDC$DtCa$BOA4$B}A($B<@T$Dg?d$DgA&$DjCJ$DrD0$D=Cu$Bf@q$B`@V$E>Cw$ABE+$E@BN$EIA`$EH@r$
26838|Dreadtalon|74|74|1|a||0|488!2K;M$
2580|Elder Mesa Buzzard|37|38|0|||0|16!Il3G$Iy3B$Ic3[$I+1'$J%3'$J:45$It4<$J,42$
5429|Fire Roc|43|45|0|e||0|161!0_4e%0k4L%/`2T$035{$0,3k$0M4{$.u3l$1;62$/Z42$0H3u$.t3P$0'3u$0g58$0X4N$/[4$$1.4($0W4`$0X4q$0H4r$0P4o$/Q4/$/l1r$0j4T$0y4E$.s3-$125K$/d4)$.k3Y$0<3j$033b$/x4%$.o3H$0K4f$/p4+$0O4^$0s4U$/q3y$//2T$0b3n$
23945|Fjord Crow|68|68|0|||0|491!,-'p&,1(&%,T'a%,C'M$,<'P$,M'g$,L'E$,6'a$,A'k$,4'S$,K'u$
1109|Fleshripper|13|14|0|c||0|39!1S<z%07;s%04=#%0.<?%2a;k$2'=*$2`<}$2f<u$1k=t$1l=<$1s=W$2E<{$1X=B$1;:k$1I:o$18:w$1b<w$1e<d$1i<y$0w<6$0z<&$0i<I$0b<($0G;`$0=;A$/g=5$0G<s$0%=D$/y=0$0D<l$1*<V$0z<Z$19<S$1?<?$1I<S$1S<P$1e=U$0W;z$0G;q$
2831|Giant Buzzard|39|41|0|||0|17!;L1A&;G13&;R1;%:u0C$:y1R$;,1R$;N0&$;E0V$;}11$:d0a$:^1)$:m0Y$
8207|Greater Firebird|46|46|4|e||165|161!1-3a$
154|Greater Fleshripper|16|17|0|||0|39!1Q>3%0F;#%1G>8$1):d$0{:^$0q:z$0b:k$0a:Q$02:z$0);%$0>:_$
14268|Lord Condar|15|16|4|e||300|35!>D,S$>j,j$>W,k$>3-f$
2579|Mesa Buzzard|34|35|0|||0|16!K,3m$J02D$JJ2B$Lo1}$LU1n$J/2-$It/U$J+1d$J50=$Im0c$L817$L$1H$I{0'$Jp0.$
1194|Mountain Buzzard|15|16|0|c||0|35!>D-)%>D,`%?8,X%?4,L%>;,N%>O-)$?R-+$?^-<$>y,Z$>y,I$?D,Z$>O,b$>X,c$>g,j$>O,l$>k,I$>B,V$>?-;$>O,Q$>w,l$
5428|Roc|41|43|0|e||0|161!1/3Y'1+3c'2U5B$2,3n$2&6J$2&4D$2O2D$2.3b$1O5F$1h1h$1^2-$0z3d$1f3V$
4154|Salt Flats Scavenger|30|32|0|c||0|61!5k1h%6<2`$5n1n$6A3S$5N3y$
4158|Salt Flats Vulture|32|34|0|c||0|61!3g3$$4z3s$5B27$4[3q$5B2E$3l2o$
5430|Searing Roc|47|49|0|e||0|161!,j62%-D5W%-x7,$-S5-$-U5A$-K56$.&6w$,&7,$-M5X$-n7-$-w6o$.W7[$,Y63$-D5?$-L5>$,j6)$
7376|Sky Shadow|55|56|0|f||0|32!0P3,$0r2q$1T38$1'3&$1m2W$1'39$0`3#$063#$1(3G$0j2E$0W2Q$0&2h$1/3A$
8299|Spiteflayer|52|52|4|||840|19!.H.{%/#.s%.>/4$.).t$.7.y$.@/&$.Z/($.d.z$.y.l$.h/+$.e/6$.s/>$.@/<$
2829|Starving Buzzard|35|37|0|||0|17!<s.0$<I.,$=$.x$=1.9$=^.P$<y.A$
2970|Swoop|7|9|0|||0|9!B,;l$BB<:$@F;$$B-<5$B3<t$BA=<$@v>`$A9;Q$Al<9$AZ;e$AV>e$AC>Q$@b=T$AJ<5$AB;y$Ai;y$B#<Z$Ae>?$AH<R$@a;=$?K;6$@u=)$BA<{$AO=[$Ai<U$A#;H$?v;*$Aq=U$AA=U$A)<^$AJ<d$?*;D$A$=g$@x=N$
2971|Taloned Swoop|8|10|0|||0|9!Do<`$DF<.$Bv<E$C1;x$BV;c$Bw;A$Cj<:$BZ;z$CT;D$D/<8$Dh<}$@.:($DI=$$Ct<%$?x:@$D(>?$Dh=^$CI<'$Bk<3$
21515|Trachela|65|65|0|a||0|478!+wZ:$
462|Vultros|26|26|4|f||1560|39!1J;o$0?<o$03=6$0O<=$0B<A$1;<N$1H<C$1F<7$2g;k$2k;I$0S:W$0M:Q$0I:C$/@:c$/I:h$/G:_$
2969|Wiry Swoop|5|7|0|||0|9!>.>m$>s=<$?<=m$?:>a$?^>?$?;>;$?U=q$@K=s$@%;x$>s;h$>s>H$>s>'$@->.$?)<Q$@%=o$?}>F$@P>.$
199|Young Fleshripper|10|11|0|c||0|39!2N;d%2@<)%3+;_$31;E$2b;y$2c;<$3G;%$3#<J$3.<.$2N<)$23:w$1b:u$1`:j$2M:m$2E:l$1}:e$2N:Z$2e:t$1y<$$1z;[$2G<>$1q;z$1R;i$3*<S$3$=*$25=+$2_<X$1b;N$1H;R$39;p$2+<X$2V=;$38<c$1a<($1b;4$
2578|Young Mesa Buzzard|31|32|0|||0|16!L>2{$M>2q$JM1G$Ka4$$KJ3j$Kr/'$K;.l$KM.<$K%.p$K*.h$Km/c$L:3:$L)3)$L,3m$Lz3-$L-.g$Jk1P$Kk0c$
2931|Zaricotl|55|55|2|e||420|17!;F.I$;2/t$;i/z$
#2|Cat|Ability_Hunter_Pet_Cat|0|0|59886|3
24530|Amani Elder Lynx|70|70|1|hy||0|D568!4
24043|Amani Lynx|70|70|1|hy||0|D568!14
24064|Amani Lynx Cub|70|70|0|c||0|D568!22
14222|Araga|35|35|4|lx||1590|15!OL8.$NK7I$Nf8)$
728|Bhag'thera|40|40|0|b||0|37!,F5Z$
21723|Blackwind Sabercat|70|71|0|b||0|478!)tU`&*'Uh%)`U($)aU9$)}Uz$*CVB$*CV3$*KV+$*nV5$)gUa$)cUm$)kUR$)yUp$~473!*dV-$
698|Bloodscalp Tiger|34|35|0|e||0|37!-a9q$.6:&$.&:)$-x:L$.<:Q$-x9Z$
2850|Broken Tooth|37|37|4|c||480|17!<v.3$=&.3$=U.Y$<V/1$
4126|Crag Stalker|25|26|0|h||0|61!8V88$7*6A$677,$6;6x$6>6j$6U7g$8t8G$7?6L$7A6W$756D$8e8R$8Z8Z$8F8Z$9&8D$6w7c$7n80$6B7'$6>78$6B7V$6r7S$928T$
28404|Cursed Offspring of Har'koa|76|77|0|b||0|496!6r-m$6T-f$6W-Y$6c-}$6v-I$6K-D$5^-%$5v-I$5Z-H$5j-s$5e-V$5y-i$6B.3$6R.@$61.0$6T.2$5{.$$66-B$5k-9$5{-9$6u.$$6i.2$6<-z$
5865|Dishu|13|13|4|h||165|11!GW6i$
28001|Dreadsaber|75|76|0|hB||0|493!8ZH<%8kHG%8GHm%4mH3$6THT$6;HU$63IK$7RGa$6UHg$5dHu$6GIc$67I-$6,IU$5qIa$5pIO$6AIT$6*Hl$5yI6$6%I`$7LGp$6NHb$6NI^$6HHJ$6iIA$7jIL$74HL$7AHD$7YIY$7TI.$7oHh$8'I$$6iI%$7zI/$7tI;$7WI?$7JIK$8KGM$8_HY$8UHg$8+HP$
3121|Durotar Tiger|7|8|0|e||0|4!B,.j$B$.u$DF.'$Av.z$D`.%$CX.&$CR.b$Bj.c$D=-p$DC-w$DU.?$Au.l$BV/S$CY.Y$D;.$$B-/&$C1.%$D:.9$C/.c$CP.P$Bp.X$C[/D$CG/=$C2/K$C>/H$Bh/;$B`/2$BV/:$BO/3$BO/B$
14430|Duskstalker|9|9|4|b||120|41!be@G$
2033|Elder Nightsaber|8|9|0|||0|41!f2B2%fcC+%f$B=$enC)$fWB=$fMB5$g9Cd$fqB5$fNBD$g>C[$enB.$eeB'$g/Cl$
1713|Elder Shadowmaw Panther|42|43|0|b||0|37!(S7y%(V84$(J8'$(98*$(?80$(78z$(Z8&$(=96$
15652|Elder Springpaw|8|9|0|hy||0|462!Mo6p$M{6D$Oo6:$N`5q$Mx6U$Mi61$Ma6c$N'6f$Mg6x$MK7($ME71$MO72$M&7-$M+6X$Lt6o$M-6M$M*66$KM6T$K=6g$K>6E$L2<g$L(<c$Kq<N$Kd<O$L2<.$L3;R$Kn;b$K<8I$KC8P$K=8l$
1085|Elder Stranglethorn Tiger|34|35|0|e||0|37!,y8K$-%8*$-)83$,}8;$,v84$-*8f$-,8x$-+8R$-38J$-$8k$-#8^$,r8t$-=8x$-C8n$
2385|Feral Mountain Lion|27|28|0|c||0|D560!75~24!KX5>%Ll6$%Kg5H$Ko5^$K{5J$L05I$K}5d$K;51$LV6+$LR63$LZ5q$M/6,$L-5j$L'4x$M*5k$L(5T$
2034|Feral Nightsaber|10|11|0|||0|41!gNBx$g=C@$gcBo$gBC($gSC<$gfCH$
3035|Flatland Cougar|7|8|0|c||0|9!B-<+%An<'%A#>N%@z;J%@(;/%B_=<$Bh=+$BA<'$B-<6$B@<t$B=;p$B5;P$B;;`$B$;w$B8;x$B&;X$B;<5$B1<S$@R;/$B.;_$At;^$@b>c$AS;c$Al;n$B*<X$A_;Z$AW>j$A';T$?I;+$BM>b$AS<k$AT>L$BT>i$@d:_$AK>H$B%=o$AZ>W$?Z;M$B-=_$B%=0$A<>5$@H;,$BV<k$A_;u$B#;h$BP<5$B4=3$@_=F$B5<A$B><i$AG<c$BH<J$AQ<J$Ac<:$AA<Y$A;;k$B4<t$Ac<c$B4=#$Af<S$~362!Bb>e$
3566|Flatland Prowler|9|9|0|c||0|9!D`=C&C(=*%CN;f%CA;a%C@:m%Cx=N%D;==%DE=<%Co;r%CZ<$%D[;{$Ds<,$D_<,$DR<$$Do<$$B{<@$DU<0$C7<0$BN=8$C<<8$BG;e$Bo;:$C_;`$CX;W$By;)$CO;W$CJ;,$BV;j$C@;p$Bp;K$BE;V$D'=L$Cg<;$D6>9$D5<H$C<<t$D3<%$D&=($Ct;D$Cr;M$Cu;U$DM<L$CJ:d$C3;U$CC<C$DM<q$DU<B$Cs?+$DF<e$DN<`$C8<g$C{>>$D,=8$Do>0$Dt<s$Dg<[$DZ<`$DV=%$D+;q$Dr<a$~362!CC=T$C4=B$Ck<}$
29327|Frost Leopard|76|77|0|a||0|496!62,S%5v,e%77-y$7%.7$6*,9$6v+p$7B.#$74./$6g.W$6s,Y$7<./$6K+y$63,'$6g+v$6x,2$6b,n$6y,B$6e,9$6h,Q$6a,+$6D,8$6i.K$6Z.Q$76.7$6v.B$6w.P$
7431|Frostsaber|56|57|0|a||0|281!^{2*%_31d$^?2:$^r1Y$_#1e$_*1[$^O2D$^(2t$^J2,$^K1s$^c1[$^d2$$_&1t$_-2%$^83($[r2q$[g2k$^e23$^[2+$^c2E$
7430|Frostsaber Cub|55|56|0|a||0|281!^637%^L2x%_?2)%_c3>%_536%_72`%_V3+%_P2Z%_l3*%^j1p%^i2V%
7433|Frostsaber Huntress|58|59|0|a||0|281!^o2F%_/3=$^X2p$_$3<$^s2h$_:2$$^Q2v$^d30$_`30$_h3;$_;2E$_32N$_.2X$_=2U$_`2z$_E2`$_L2P$_f3&$_a2f$_p2v$_<3/$^u31$^l2n$^Z2a$
7434|Frostsaber Pride Watcher|59|60|0|jB||0|281!_M3B$_U2q$_T2_$_h2q$_+30$
7432|Frostsaber Stalker|59|60|0|a||0|281!^J1`%^_3&%[y2{$^c3A$^Q1m$^C3@$^X36$^v24$^L37$^R1}$^[2L$_-2D$^)3'$^o1t$^T3/$^k39$^r3A$^02g$[q2b$^H3($^R24$^Z1f$^H2q$^92r$^A2}$^02z$_-24$_#2>$_22<$_>25$^o2a$^m3($^{2n$^k2O$^m1d$^c1p$^t2x$^c2i$^c2V$^Z2<$
16348|Ghostclaw Lynx|13|14|0|hy||0|463!IF6W&IN7?%I.6j%I47/%HS8w%Hn8z%IP6Z$Ii6^$Il6N$Ib6@$IM6B$I56n$I>7=$I@9o$I99h$HD9X$HO9Q$H-8O$Hf8t$H^8z$H*9-$I66T$Ht6v$HK8-$HV80$H387$I$9@$Ht96$HZ9>$Hc9Q$HS9C$
16349|Ghostclaw Ravager|16|17|0|hy||0|463!G)9A%G@;R%G[;z$Gh;k$GG<3$G5<.$GW;X$Gl;U$Gr;L$Gb;?$Gs;=$GN;-$Gb:}$Gs;+$Gr:v$H29j$H*9p$Gs9a$Gp:M$Gj9E$Gk94$G[9.$Gd8h$G[8y$Gs8f$Gn8[$GL8r$Gn8J$H'9_$G[9u$GS9q$GB9k$GY7r$GN8$$F^8)$G%88$Fv8@$GG95$Fx9<$GO:f$Gj:Z$Ga:a$G;:a$Gj;$$GF;o$
21022|Grovestalker Lynx|65|66|0|hy||0|475!9Iae%8Ia}$8Ua{$8Ib5$98bJ$8sb3$94b4$9HbG$96b%$9Db($91ao$9(ap$9:ab$9@am$9PaT$9_ae$9SaK$:$ae$
2407|Hulking Mountain Lion|33|34|0|c||0|15!Q`6;&R&6H%PV57$P43z$PT4Q$R&6w$PF4Y$Pc4($PN4=$P(3v$Op3u$Q{7O$Qw7E$QT6)$R+6Q$Ns6^$R;6u$O77$$O26t$O$7($NF7E$Nl8)$NQ7V$Nl7C$
5828|Humar the Pridelord|23|23|2|bw||660|11!Di3d$
17202|Infected Nightstalker Runt|7|8|0|||0|464!'o+x''W*o&)&*.&(n)q&)$)h&);)c&'Q+-%'d+L%'e+m%'I,,%&n,A%)5(A%)9(`%)_(h%*'(B%)2**%(v)T%)*)Y%)D)%%(v)>%)$).%(s)+%)s(m%(G+m$(9+o$'a+#$'O*z$'r+2$()+4$'z+:$'o+L$'y+K$'}+T$'O+d$'O+y$'>+F$&J,($&U+j$&Y+X$&V+.$)D(e$)v(a$*?(1$(u)q$(Z*#$([)a$(X)p$(H)r$)`(Y$)M)j$)F)>$)^).$)=)6$*.(q$)D)6$(e)#$'R*f$'P*m$'j+%$'E+A$
2522|Jaguero Stalker|41|41|0|b||0|37!%J7i%%R8#$%W7s$$o7Y$%08#$$y7{$%u7U$%87t$$t7k$%=7l$%57k$%[7h$%l7q$
1199|Juvenile Snow Leopard|5|6|0|a||0|27!>C8%&>S7*%>K7?%>87g$>D8=$>C8K$>g7G$>Y7N$>R7k$>H7p$>H7Y$
731|King Bangalash|43|43|1|a||0|37!+#7b$
977|Kurzen War Panther|32|33|0|b||0|37!./6?%
976|Kurzen War Tiger|32|33|0|e||0|37!.06>%
2032|Mangy Nightsaber|2|2|0|b||0|41!fh@-(fa?w&fR?j&fV@6%f`@6%fI?j%fq@&$fE?^$fE?n$fV?o$fV?g$fD@%$f`@>$g+@6$fh@%$fh?n$f`?f$f`@.$
2069|Moonstalker|14|15|0|b||0|42![P<%%UV>t%Ul>?%Uk>T%U}>0%[X<&$[L<2$Un>+$UP>8$U_>($Um>r$U8>G$UO>k$U5?*$UH>u$ZR<R$V??D$Un>d$UX?($V#>t$TE?D$Uj?$$[->'$Uu?+$V3?1$Vi?<$[=<%$Zn<x$TV?:$UH?+$Zf=7$Zr=1$U?>U$V:?%$TX?C$V6>L$Zl<I$Ze<A$ZK<.$Z^<t$[%=9$TU?2$Z1=4$[$<d$
2071|Moonstalker Matriarch|19|20|0|||0|42!^P:y$Rv>A$RX?H$S1?n$Rz?T$S(?M$Rk?$$R{>w$^e;4$^d;#$_<:[$_C:d$
2070|Moonstalker Runt|10|11|0|b||0|42!Y:?$%Y)>l%W*=z%Z{>G%[5=f%Y-=T$X_=T$Xg>/$Xt>#$ZW>8$Zd=x$Xo>d$Y5=I$Zg>,$Y)>%$[3==$WL=b$YD=C$Wa=d$Xn>G$Z&>{$X5>R$Xy=d$W;>2$Vt=v$Z)>s$W<>'$WH>Q$Y2>y$W{>s$Vz>($Yw?($WG>?$YO>{$[2>&$Z(=s$XU>Q$[-=y$Z9=o$ZT>#$W7=x$Wt?/$YY?:$[3>8$X/?-$W{?;$
2237|Moonstalker Sire|17|18|0|b||0|42!T&>5$T#?Y$RL?&$Ri>&$^Q;2$Rn?R$UH>x$Si?B$T+>v$Su>r$T+>0$So>W$Sr>4$T:>1$Ry?2$Rv>n$S:>I$Rj?C$^k:v$T$>=$Su>>$TY?6$
2961|Mountain Cougar|3|3|0|c||0|9!<t;E$<h;A$<Z;D$<Y;`$<Q;Z$<Y;U$<c;V$<l;`$<t;V$=#;`$<t;h$=+;h$=+;y$=+<'$=#;y$=#<'$<u;y$<t<'$<k;q$<};q$<l<'$<t<0$<l<8$<u<@$=#<8$=+<0$<}<0$=+<@$=#<I$=+<Q$<u<Q$<}<Y$=+<d$<t<Y$=#<l$=#<d$<t<c$<l<Y$<e<c$<l<l$<d<t$<t=+$=#=3$=+=+$=+<t$=#=#$<l=#$<l=;$<l=3$=+=;$=#=T$<u=L$=#=D$<t=D$<l=D$<d=<$<t=;$<U=;$<Y=C$=+=L$
2406|Mountain Lion|32|33|0|c||0|15!O'7u%No7p%Nn7e%Pd5E$PV4I$P[4;$P.4[$P63v$NY8,$Nc82$OA82$OU84$OL8($Nl82$O580$N}8$$O-8,$O>6Z$NW7S$NZ7F$Nd7W$NH7N$O.7.$NH7?$Nu7{$~24!Na7l$
4124|Needles Cougar|27|28|0|c||0|61!7:87%6}5G%755=$:.;8$7=4g$7C5)$7E56$754h$6Z5Q$:P;F$6Y4_$9Y:s$9p:j$7-4g$694?$6e8O$7`9:$9r;C$8r9Q$8h9Z$7&7t$9%:u$7=8s$6W6`$9%;#$685($7T6E$6(4H$6A5>$6.4^$8?:h$8*9z$6:4l$7{:9$8Q:q$83:%$7@5}$7`9_$7g:)$
2042|Nightsaber|5|6|0|||0|41!e>Al%dfAY%d-AA%dXAM%d?AD%d-A3%d5AK%e3?+$e1?:$dz?;$e)A[$dj>r$di?K$e4Ab$dMA3$dHAK$d%@{$co@t$dr?2$dr>{$dL?y$d5?o$dF?o$dhA)$d>?f$dGAB$d%A($dO@?$d%@5$d6@6$dp@O$
2043|Nightsaber Stalker|7|8|0|b||0|41!c<B$%c2?n%cEB{%dfC%%dQC5$c2?^$c9?[$c/A&$baAK$c#@W$dMC=$bwB?$byBV$c(?w$cJC($bPAO$bnB4$c1@g$bjAS$bNAW$bsB&$bbA[$c2B<$cCBr$dZBv$dEBx$cB?^$
17203|Nightstalker|8|9|0|||0|464!+7*E&)V*m&)D*k&)$*[%*x)'%+Y)H%*P*k%*&*s%),*U%)d)v%)x)l%)x*'%*3*%%*J*0%)y)N%+a)C$+=)X$+H*<$*u*l$*k*n$)^+$$)S*A$)k*j$)N*v$)>*u$)@+)$)G*S$)C*=$)+*@$)a)Q$)W*'$)m)}$+=)F$+C)A$+N)p$*w*c$*}*I$+:**$*{*($*{)o$*})y$*s*;$*Y*_$*1*G$*,*>$+H)G$+K)8$*8)4$*H)5$){)-$)a)j$)u*D$*2*Y$)h*?$)j*W$)W*u$)g+#$)0*t$)L*0$).*7$
736|Panther|32|33|0|b||0|37!.(6?%-D9D$-a9M$-C96$->9P$-S9#$..93$-x9$$.&9M$-S9F$.$9+$.59<$-m9L$-_9;$
28097|Pitch|76|76|0|bw||0|493!5WF%$
10200|Rak'shiri|57|57|4|oB||165|281!_527$
2732|Ridge Huntress|38|39|0|h||0|17!;T.u%;{/k%;n.}%;?/O%;t/M$:i.F$<0.G$;*-l$</.6$<,/1$;G/T$:i/@$;T/R$;y0.$;D.-$;}/}$<J.Y$<(/:$;0/L$:n-x$;Y.p$;;-x$;U.f$:r/:$;y0;$;%/B$;y/,$<10;$;r02$<+01$<'08$;_/s$;M/Y$:a/+$:p/V$</.X$;s/x$;M/K$
2731|Ridge Stalker|36|37|0|h||0|17!<K.&%<T-j%<u-x%<F/v%<q.-$<-/c$<:0&$<F/5$<D0%$<8.-$<--{$<:/p$<Z/8$<z.C$<R//$=,.7$<G/D$<O/?$=U.X$<Q/U$=W.O$
2734|Ridge Stalker Patriarch|40|41|0|h||0|17!;_1B%;41+%;q1@$;i1:$;V1l$;b1O$:s1#$;20F$:}1%$;(0t$;<0U$;y17$;R1`$:w0W$:j0T$;D0z$:U0X$;M0y$;L0j$;#1[$
20671|Ripfang Lynx|68|69|0|hy||0|479!=OU?%=VUE%=xUX%=xUL%=PU4$=^UP$>.UI$>6UL$=sUE$>)U@$=gUI$=hU8$=`U*$>;Tp$>@T}$>HU5$>AU=$
18982|Sable Jaguar|67|68|0|b||0|D269!40
3243|Savannah Highmane|12|13|0|lw||0|11!H$70$E;5P$E85Z$H(7$$G.6o$F(6S$
3415|Savannah Huntress|11|12|0|c||0|11!FX6{'E85`&G'6d&H+6w%H/7'%E>5X%Gt5E%F,6S%Er6(%Gz6}$E/5[$G66Y$G36h$H37.$EQ5Y$H,70$G-6V$E45S$E95I$FN6b$F[6m$EH5^$Es6a$E(6o$E.5w$F*6L$EA5l$F)6_$Ew78$E)5k$Ek74$Ek7>$D}7'$EK5l$
3416|Savannah Matriarch|17|18|0|c||0|11!Dq3U%Df3`%DK3i$Dx4=$Da4%$Dq3`$D_3B$Dh3S$
3241|Savannah Patriarch|15|16|0|lw||0|11!Gt8k$HF8[$HL7v$Gu8A$H59&$H)8_$Dl3b$
3425|Savannah Prowler|14|15|0|lw||0|11!H25t(G(9Z(Da9*'Ey9['H:5D&CS8w&HN5z&D?8x&H45a&H&5G&Dm91&EV9Q&C:4B&DJ90%H>5f%Do8m%Fz9^%Cl8p%FH9S%G19o%Gy5I%H-6/%H*5}%Fc9c%E%8e%DD9.%Em3G$IV4,$HE5w$IV3}$EV3B$EH38$D=8o$Ec3:$Ib37$FV9B$J)30$Em3;$Iy32$G-9o$Dq9;$ET93$H85L$H$6,$Dk8d$FZ9I$H85X$DY9+$DZ9#$DN4:$Is3,$Dd9/$F'9a$H/6'$D{8Y$D+4K$CS4m$C:4U$
768|Shadow Panther|39|39|0|b||0|38!39-C%1/,R$34-M$2T-I$2X-1$0g-e$2K,>$2.,6$1h+w$2A,;$1V,*$
2175|Shadowclaw|13|13|4|||120|42!Y1>p$
684|Shadowmaw Panther|37|38|0|b||0|37!)o7p$)l7N$)z7J$,/6:$,V64$,P6($,F5Y$,75X$,H5g$+q63$,?5P$,k5k$,Y5j$,k5X$,q5t$+<7M$+@7X$*M7Q$*e7P$*f7}$+y6<$,(63$+-7`$*17J$
28297|Shango|76|76|0|hB||0|493!8sH=$
729|Sin'Dall|37|37|0|e||0|37!-58i$
1201|Snow Leopard|7|8|0|a||0|27!@a8S%@A9(%?T9a%?%9H%?05S%>B5-%>R5%%>f4c%>O6[$>-6l$>.6d$A/7J$A47;$A07m$@s8)$A/82$A'8=$@e8_$@N8j$@@9?$@<96$@(9U$?^9n$>u9U$>z9B$?E9B$?K9N$?n9N$@=9M$?<9=$?V8Y$?O8q$@Z8M$@W82$@P8<$@J8($>86^$>96N$>G6J$>g6`$>D6Q$>[5t$>a5i$>g5s$>Q5c$>Y5Q$>E5Y$>t5Q$>i5J$>l5,$>m5A$>K58$>S51$>H4{$>K4q$>O4_$>`4Y$>F4R$@P1v$@`23$
15366|Springpaw Cub|1|1|0|ey||0|462!Q<:v&Qf:H&QQ:H%Q_:O%Q6:S$QB:R$Q@;$$Q?:I$Qe:n$Q_:s$QG:?$QT:>$Qi:S$Qc:@$Ql:^$Qe;*$Qd;?$QM;>$Ql;<$QT;E$Q_;F$QD;6$Qo;G$Q%;&$
15372|Springpaw Lynx|2|3|0|ey||0|462!Q0:w%Q+;+%Qb;a%Qf<'%Pk:n$Ps:p$Pu:d$P};#$Q<:w$Q0;1$Qk:F$Qt:B$Qs:J$QK::$QC;D$Q8;E$Q:;<$R?;.$RA;A$RE;8$
15651|Springpaw Stalker|6|7|0|ey||0|462!Pi9a%Ml9c%LM;-%NX:'$Nb:3$NA;>$NG;E$NL;V$N@;p$MK;/$M_:n$Mm:Y$Nb9l$Na9z$N/9V$Mz9D$N*8L$NQ7T$N)7d$Mv7E$MX7w$M`77$N(7/$Ma9<$MV9H$MI9O$M<9O$M%9F$M,9N$M49U$M)9a$M<9`$MA9y$M5:1$M;:'$LY:0$Lt:/$M<:8$M4:@$M<:H$MC:A$MD:S$M>:Y$M6:c$M,:V$Lf;2$Lb;y$Lb<,$Le<@$LM<G$LP<3$LY;=$Lc:{$Lj:r$Lq:?$M;9r$N79q$LZ<@$PW9a$Pj8^$
16347|Starving Ghostclaw|9|10|0|hy||0|463!J?9)&JP8W&J'9%%J:9?%JD8s%JI8c%JZ8a%J:8D%JH7Z%JP7P%JD7M%Ji9'%I{96$JC9/$J97z$JA7a$J[8T$JO8n$JT8}$JW9/$Je9=$JK9P$JX9L$J?9X$J'9c$Ho9h$
2384|Starving Mountain Lion|23|24|0|c||0|24!Mz6L&N96i%Mg6L%N;6C%N86S%Mp7j%MA7j%M-69$M`6k$Md5{$NW7$$M{7t$N(7f$M56R$N#6U$NV6A$ML6Z$M^6^$MU6F$Mi6F$MZ6;$MM6<$M^6*$NG6D$MN6J$Md7e$M57<$N*6v$Me7M$ME7<$N%7I$MM7s$NY69$N%6c$
682|Stranglethorn Tiger|32|33|0|e||0|37!-v6%$-462$-)6)$-_90$-x97$.69,$-L6o$-;6)$.09C$-L9-$.'9=$-C9'$-:6;$-f63$-^5t$-U62$-g5}$-n5r$-K6:$-C62$-L6)$-^6[$-S6D$
772|Stranglethorn Tigress|37|38|0|e||0|37!*x8#%+,7.$*B7>$,'64$*:7K$,O5a$,Q5P$,o5a$,`5O$,b5s$,Q5t$+x5u$,X5{$,A5a$+e6,$+y6+$*V7}$*w81$,b5b$,96D$*u7/$*d83$*[7X$*h7E$*P7?$*J77$*X7$$*b6y$*a7-$*X7r$*T7d$+$7r$+58*$+$7J$*O7.$*C70$*o88$*g7;$++7O$*E7H$*m8($*m7W$*o7b$*u7k$+?7k$+}5}$,)6D$*}7Y$++7{$+M7>$*A7P$
767|Swamp Jaguar|36|37|0|h||0|38!1z/W%2$/?%2)/S$1c1'$21/m$1l0.$1^0;$1u0A$1u/1$2A/E$2B/T$1C/_$2%0K$1o0`$1n/n$1q0N$2E/e$2#/J$1v/F$2H/w$1{08$260;$130R$1+0L$1A/l$0v07$1t.N$1f.D$1k.<$1w.s$1)0;$1+0t$1.15$1H0&$1R/u$1X/Y$1f/U$1^/J$1m/:$1f/C$1f/2$1m/*$2&.Q$260,$
5807|The Rake|10|10|4|lw||331|9!D*<$$
4067|Twilight Runner|23|24|0|b||0|81!MuBv$MaAl$M1Ad$MoBg$MZBm$N(BZ$MfBu$MrBW$M{Bf$MyBI$N(BJ$MqBH$M_BW$MiB`$MeBg$
2031|Young Nightsaber|1|1|0|||0|41!ez?{&ez?s&em?w&ed@-%f=@N%f(?j%f0?s%el@(%f'?^$f4?P$f=?v$f,?T$eY@E$ej@X$em?n$eb@>$ed@H$en@N$
683|Young Panther|30|31|0|b||0|37!-h7'&-c6x%-w7:%.>7p$.I8*$-M8:$.@7/$-[7{$.P7Q$.@7O$-W8:$-a7`$-h7i$.&6o$.*6}$.'7-$.06v$-m6l$-a7/$-_6o$
681|Young Stranglethorn Tiger|30|31|0|e||0|37!.08Z%-J7X$-U7o$-T7P$-_7V$-K8)$-u7p$.,7@$-f8L$-o8:$-48?$-f8+$->89$-o80$.=8v$.08f$.E9($.,8t$-y8R$-w8J$.>7<$-Y8B$
11360|Zulian Cub|60|60|0|e||0|D309!11
11365|Zulian Panther|60|60|1|b||0|D309!52
15067|Zulian Stalker|61|61|1|b||0|D309!1
11361|Zulian Tiger|60|60|1|e||0|D309!35
#38|Chimaera|Ability_Hunter_Pet_Chimera|2|1|55492|1
12801|Arcane Chimaerok|60|62|1|f||0|121!4QGA%47GN$5pGa$62Gu$5WGk$5HGX$5@GO$57GG$
21033|Bladewing Bloodletter|65|66|0|g||0|475!9>`+&9b`9%9%_y$8z_t$8}`&$9*__$94_z$9B`=$9e`-$:$`2$:#`:$:8`7$:1`0$:B`C$:O`D$:Y`A$:8_s$:+_q$9p_V$9W_V$9I_V$9:_T$9>_K$
10807|Brumeran|58|58|0|f||0|281!Vz0M$
7448|Chillwind Chimaera|55|57|0|f||0|281!X)/[%W_/;$Wk/A$WW/D$Za/@$XH0=$XW0=$X5/K$WY/s$Wq/`$Wb/e$XD/Y$WV/^$XJ1h$X71t$XW1'$Xu16$XN1y$Xh1E$Y-1($Y11K$Yi1r$YD1U$ZZ/p$[0/g$['/g$Zg/l$[K0#$Y00g$ZY/T$
7449|Chillwind Ravager|57|59|0|f||0|281![m0u%[^1+%[F1;%^41E$^*1B$[m2-$[q1m$[q1;$[}1V$VG0>$^n13$[?1a$^r0`$^X1?$^i0u$^H1$$WI0H$^w1H$^[0i$^G1:$^+2'$Ze0V$WF0X$[:0Y$[v0k$[_1D$_50{$[r0}$_#1<$[Y0z$^01.$[W1:$_+1)$[a1v$[P1f$[a1S$
6167|Chimaera Matriarch|28|28|0|||0|81!GsBS$
12800|Chimaerok|60|61|1|||0|121!5/GT%47G;$5{Gs$4uGL$4TGN$6)Gs$5eGv$
12802|Chimaerok Devourer|61|62|1|||0|121!5mGG$5kGX$6EGn$6GGe$5bGc$5PGb$5FGj$5@Gb$57GW$
7447|Fledgling Chillwind|53|55|0|f||0|281!X77.$Xa3=$Xd3p$Xq4;$Y#3E$Y:35$Ya2C$YT2c$Xi5W$YU5?$Y*4&$Xg6;$Yr4%$Z'4K$
4031|Fledgling Chimaera|25|27|0|||0|81!H*B_$H*Bp$H8BF$
24673|Frostwing Chimaera|70|71|0|f||0|491!(90&&(`/x%()/m%(N/o%)}01%(Z0*%*#0;$*00+$(J/}$(@/T$*&/i$(4/X$(0/y$(7/k$(@/k$)s/N$)l0&$*-/d$)r0=$)s0+$)i/W$)e/n$)i/y$*'/v$)m/c$)r/m$*,0$$
12803|Lord Lakmaeran|62|62|1|f||0|121!67G_$
8764|Mistwing Ravager|52|53|0|||0|181!S3+F$T)(m$S+)G$Ry**$SE*k$T))z$S#)Q$SR+6$RM)x$S-*I$
8763|Mistwing Rogue|49|50|0|||0|181!Mn0'$Mw1)$Mk/U$N(1k$O+/B$Mx0K$Ma/G$
20932|Nuramoc|70|70|2|j||840|479!=CR3$<'U*$A^Vd$
8660|The Evalcharr|48|48|4|f||120|181!OE2,$
21879|Vilewing Chimaera|68|68|0|g||0|473!)bS9$*^SD$)WRE$*-T>$+DOc$
4032|Young Chimaera|23|25|0|||0|81!HfB3$HfC4$
#45|Core Hound|Ability_Hunter_Pet_CoreHound|0|1|58611|1
11673|Ancient Core Hound|62|62|1|e||0|D409!15
11672|Core Rager|62|62|1|e||0|D409!2
21108|Spawn of Uvuros|69|69|0|g||0|473!),Pn$
10430|The Beast|62|62|3|e||0|D229!1
17447|The Kurken|12|12|0|||0|464!+.)1$
21102|Uvuros|70|70|1|g||0|473!)GP1$
#8|Crab|Ability_Hunter_Pet_Crab|1|0|53548|58
17217|Barbed Crawler|7|9|0|p||0|464!&O,H%&3,F%+N([%+s)9%+g)G%+q)P%+j)W%+p)c%+h)f%&K,@$&A,>$&#,8$)V(A$)_(;$)e(4$)z(1$*.(*$*/'z$*@'y$*8('$*H'j$*L'r$*f'l$*Z'b$*v'h$+$'q$+-'}$+2(5$+7(&$+G(L$+M(f$+T(l$+_(h$+h(k$+n(s$+m(}$+t(l$&C,X$&3,k$&N,{$&@-2$$y-2$%#,u$%r,T$%l,@$%L,H$%X,?$
4823|Barbed Crustacean|23|23|1|n||0|D48!3
3812|Clattering Crawler|19|20|0|f||0|43!PM@h%R'@g$PY@s$QC@b$R4A0$P`A#$Q<@j$QM@Y$P<A*$R+A($QqAA$RCAd$Pl@q$Qf@f$PEAD$R4A?$Pb@j$OvA3$R5@i$Pk@=$QK@H$P/A2$P`@Y$PV@Q$R=A9$Pr@d$P6@s$PRA2$R;@q$R%AA$QvAJ$
3228|Corrupted Surf Crawler|10|11|0|f||0|4!JV/q$IL/B$
18241|Crusty|31|32|4|e||360|101!F7F&$
3108|Encrusted Surf Crawler|9|10|0|n||0|4!JP/e%J./d$J[/q$J*/[$JR/y$J;/_$JH/n$Jl/d$Jf/v$I}/R$J@/f$
2233|Encrusted Tide Crawler|18|20|0|f||0|42!Su@6$Sl@@$[}<P$[o<=$[s<Z$[s<H$[W<Z$[V<e$[><k$[E<d$[h<Q$T+@:$T%@J$T2@E$[=<Y$
12347|Enraged Reef Crawler|30|32|0|n||0|101!DuEq$EQEn$E5Ei$E?EY$EWEX$EdF)$EsEP$E*F.$EdE?$EEE}$DgF($DfEZ$DzEb$
24478|Fjord Crawler|70|70|0|n||0|491!-%0i&-n0z%+y0;%.51(%-y0z%+{0N%,>0M%..1'%,40_%-g0l$,,0?$,-0-$-:13$+t0$$*c/v$+v0-$+306$,'04$-61($-00b$+o/u$+^/g$.@1)$+*0?$+K0.$*l0%$-_1A$*{03$,&0G$,U0q$+<00$*Z/n$+f/n$+x0I$*r0+$-K1/$.O1($+`/v$*Q/f$-L1S$-T12$.@0q$.G0z$.E0i$-Y18$-B0`$,20_$,.0P$,z0c$-10k$
23929|Giant Tidecrawler|68|69|0|e||0|491!-5&m&.4'2&-R'.%-U';%-c'.%-u'>%.%'=%-.',$-'&}$,Q&T$-1'5$-;&x$-<'-$-<'5$,{&m$,b&V$,H&o$,@&f$,8&^$,H&^$,0&T$,@&S$-1&y$-T&g$-g&f$-w&f$-D'6$-F'?$-D'&$-Z'($-_'>$-g'5$-g'F$-w'F$-x'6$.&'N$..'F$.$'+$.5'=$.?'6$..'&$.H'$$.?&v$-x'&$.7&n$-n')$-g'%$-C&w$..&g$-L&n$,Q&f$+3%{$*Y&)$*L&+$*A&2$,d&f$,Y&[$
33712|Golden Crawler|5|6|0|p||0|462!LH<l$L5=$$L8<k$Ky<t$Kd<f$KV<d$KV<Y$KX<C$K^<,$N2<4$NZ;f$NZ;T$
26521|Kili'ua|72|72|0|f||0|488!.Y<5$
25481|Landing Crawler|68|69|0|n||0|486!.BKL$.PKN$.xL'$.6KM$,_HZ$,GI9$/'KY$/3Kf$/*Kx$.zKa$.oKl$,CIO$,<IS$,PH}$/0Ko$,EI0$/'Kg$
1088|Monstrous Crawler|43|44|0|p||0|38!/H-3$2o,&$1#+s$0_+v$2F+x$2<+q$1b+f$/J,p$1:+l$21+t$3X,m$
3106|Pygmy Surf Crawler|5|6|0|e||0|4!F3.n%CA0E%C@0O%C^0+%ER.t$G8/&$F=.O$G-.s$Fo.w$F0.z$Em/#$D</I$F=/0$Ch/`$CA07$FZ/:$G6.v$Fo/7$EL/5$FT.P$F/.`$FM.{$G./B$FG/:$D^/:$Fc.V$Gb/3$Fv.k$G?/B$EE.}$Ev.l$C80V$G:/:$C80`$C805$CL0.$Ce/v$Cd/m$Cn/m$Fg.{$Fh.j$CZ/w$Ff/B$CI05$Cc0$$Fw/B$CH0=$
2231|Pygmy Tide Crawler|9|10|0|f||0|42!Ya?Q(Y3?E&XA?d&Wo?g%Y=?S%Y*?f%YR?T%Y2?W%X(?m%W}?c%XE?n%X6?d%X+?V%Y#?N$Y1?M$Xp?l$Xa?n$X^?g$X2?m$X3?Q$Yi?L$X8?s$Yg??$X$?S$X`?Y$XN?_$X:?U$YE?H$YW?J$
2236|Raging Reef Crawler|20|21|0|n||0|42!Rv@p%Rs@m%^E;q%S*@O$Ry@_$S0@V$S)@^$S)@n$RvA%$^i;m$^E;^$^[;p$^2;p$^U;h$^.;z$^%;v$^*;p$^)<'$[v<1$[k<$$S0@7$
2235|Reef Crawler|15|17|0|n||0|42!U6?p%[F<x%[Y=C%[c=t$[M>%$[V=b$[b=9$[P=O$[_=[$[Z=h$[Y=r$U0?a$U(?d$TU?g$Tq?^$
33713|Rotting Crawler|12|13|0|n||0|463!G[<E$GP<K$HH<V$Hs<O$
830|Sand Crawler|13|14|0|p||0|39!3X;r(3Z<0&3P<x&3U<m&3b<=%3T<s$
831|Sea Crawler|15|16|0|f||0|39!2r=['2j=g&3:=8%2e=f%3,=F$
1216|Shore Crawler|17|18|0|p||0|39!0'>@)/u>?'.t=m&//=x&.p=b$.O=?$.}=s$.}={$/2>$$.L=7$
922|Silt Crawler|40|41|0|p||0|38!3,,L%3<,_%0+,N%3M,p$3E,g$3M-'$2u,3$3M,x$/Z,g$3U-&$3B,q$33,N$3L-4$30,X$/y,B$0=,9$3&,V$2`,-$2l,:$2u,@$0%,U$06,/$
17216|Skittering Crawler|6|7|0|p||0|464!&[),&&_(Z&'z,C%'M,9%'',=%%c+D%%f+*%%c+S%%l*M%&)*B%&@)Y%&@)G%&M);%&V)4%&X(x%&d(h%&a(S%&^(J%&e'}%&p'g%'%'Y%'-'`%'F'i%(7'p%(i'd%(s'i%(X'}%)A(>%'Y,8$'?,>$&4,'$%g+q$%e*x$&?)f$&J)U$&J)4$&b)%$&^(e$&d(2$&_(<$&d'j$&`'p$&q'q$&t'X$&n'P$'>'f$'^'j$'W'q$(K'n$(Q'h$(^'i$(s'a$(c'o$)4'x$)E(7$)L(E$)O(;$'c,=$%j+y$%k*}$
4821|Skittering Crustacean|22|22|1|n||0|D48!11
4822|Snapping Crustacean|22|23|1|n||0|D48!18
2544|Southern Sand Crawler|40|41|0|f||0|37!$y9V%$y94%$b89%$e9F%$c94%%I9'$%@8i$&(8N$$v8L$%#9%$%-9f$$j8r$%C9>$%G8x$$v8w$$k9i$$_8y$$v9x$%/9p$
3814|Spined Crawler|20|21|0|n||0|43!R*AK$RWAR$PFA7$PIA'$QwAZ$QD@N$PqAB$R$A4$Q*@z$R>Ak$R$@}$P`AA$PyA*$P$A:$P7A6$RAAK$P=A1$P.AB$QZ@W$R*@s$RCAC$Q;@W$R,A:$QvA)$ROA;$R.Aq$RLAH$Qw@s$QJ@i$Qm@C$P8A($P@@x$R.@c$PN@X$Qd@P$R4@{$
3107|Surf Crawler|7|8|0|e||0|4!BB.s&D^.N%I2/C%Cb.N$Hl/U$D8.w$DB.J$D#.A$CO.{$D&.}$B//-$Cj.5$IC/D$D'-n$Ch-x$DN-e$B6.d$BT.B$C(/D$D8-g$Ir/:$B=.Z$Cg.i$Be.m$Cx.p$C$/U$Cc/+$Hw/H$A}.c$BG/B$D$.'$B^.[$D+.>$DH.j$C</_$C{/*$BN.P$Ao.u$CZ-n$Bz/9$Bt/2$CH/3$Bs-z$BV/+$Dh.6$I,/<$Df-m$D2.V$Cl.$$Al.c$I</I$CS/+$D*.P$CO/K$DD.[$
2232|Tide Crawler|12|14|0|f||0|42!V+?f&Zp>Z%VG?^%V%?P%[f>@$[V>N$['>X$U[?f$Z[>a$[->P$[3>Y$[>>H$[E>M$[@>W$[[>E$Z`>L$ZK>X$ZS>O$Uv?M$UQ?R$Ue?Q$Uo?I$
2234|Young Reef Crawler|10|11|0|n||0|42!WI?k%ZD?-$Yw?L$Z,?D$Z<>r$Z?>f$Z;>}$W_?j$W7?m$WR?`$Z8>k$WQ?v$Y{?>$Z1?:$Z;?3$Wd?T$
#6|Crocolisk|Ability_Hunter_Pet_Crocolisk|1|0|52399|3
24047|Amani Crocolisk|70|70|0|||0|D568!5
20773|Barbscale Crocolisk|68|69|0|a||0|479!=pT{%=pTp%>%Tt%=xU+$=yTn$>%U&$>1U%$>#U1$>/U-$
3231|Corrupted Dreadmaw Crocolisk|11|12|0|||0|11!I(37$~4!FD3;$
17952|Darkwater Crocolisk|67|68|0|||0|D269!60
4841|Deadmire|41|41|0|a||0|141!;=4.$
5053|Deviate Crocolisk|18|19|0|a||0|D43!14
3110|Dreadmaw Crocolisk|9|11|0|||0|4!F:37%Et3'%IH2w%G739%ER2w%I&31$H[3.$I33.$Gd30$Hm3-$F%3-$I-3'$Fn3:$FI36$G&3<$E&2j$Iv2s$J)2o$Dn2h$EH2r$~11!H13<%HH38%Hw35%G.3C%FQ3B%F_3=$Fv3@$Ee3'$Hg36$FE3A$IT2y$I>3'$Gw39$D_2f$I)39$IN3*$H.3F$DN2[$F+39$
4341|Drywallow Crocolisk|35|36|0|||0|141!>-52&=82A%>h3P%>c3c$>v4U$>-5c$>b4C$>c4Q$>n4O$>U4?$>)5)$>R3}$=v5R$>S3o$=l5S$>&59$>%5j$>75[$=w5c$>15q$
4345|Drywallow Daggermaw|39|40|0|||0|141!:=3o%9p3a%:K4B%:x3s%8j3j$8b3a$9q3.$9W2x$9s2p$9.3^$:D4$$9k2}$9=3X$9h2f$9Y2k$9M2m$:T3_$9d3Y$:D4z$9O3V$:a3Z$9c37$:05($;p3}$9N3J$9`3%$;b4;$944,$9F2{$8u4i$:J5($9%4K$9?43$9F4:$9Y3?$8l4[$8p4O$8q3r$934<$:A43$9k5H$:g3f$;Y42$:I3d$8z3v$9;4E$9.4B$9u4#$:H4i$9c4#$9b3D$9n3I$9u3c$9k4Q$9f4q$9Q4X$:d4D$9r46$9v4`$9$4,$
4343|Drywallow Snapper|37|38|0|||0|141!<Y53%=D5-%<y5,%<74z$<n4W$<96&$<R6/$<i4j$<O68$<Y4{$<X5b$<[5C$<T5G$<T5S$<A53$<:5C$<G4V$<a6/$<A4b$<<5,$=>5I$<54h$<84V$<T4R$=D6)$==5{$=35u$=;5p$=:5Y$=`5*$=+4k$=K56$<v58$<N5h$=p5($<95S$==56$<o4t$=&4{$<^6&$<H5s$<A5n$=w4u$=T51$<B5z$
2635|Elder Saltwater Crocolisk|38|38|0|||0|37!+D8T$,{:%$,795$,Y9=$
2089|Giant Wetlands Crocolisk|25|26|0|||0|40!Fm5'$F^5/$G/4x$G=4U$GC4^$F}4z$Fn55$Fr5=$G+50$F^5G$G24/$G&4j$GH4%$
17144|Goretooth|65|65|4|||480|477!/zeG$/Cf:$1Bc0$,9`7$/'ea$
2476|Large Loch Crocolisk|22|22|4|||300|35!@_.%$@6-v$
1693|Loch Crocolisk|14|15|0|||0|35!@?.7&@7.G&?R.>&?F.G%@L.[$@C.&$@,.C$@8.3$?W-g$@@.J$@P.=$@G.<$?;.&$@,-x$@[.0$?R.6$@#-o$?u-k$A0.0$A&.)$
28002|Mangal Crocolisk|75|76|0|||0|493!6jHe%7xFJ$5uF#$5wEr$5kF)$6<Ey$6?F+$6%F)$6;FO$6=F^$6-FI$70Fp$6tFu$7&I6$6aHT$65Ej$64G1$6rFn$6NFq$6GFi$7BFY$78Fj$73FZ$6zIP$5vF1$7RFl$6pG6$7GFj$7SGI$6rIV$6rHy$7FG1$7JG<$7AG'$79G:$7JG$$7,Gm$7(GO$7/Gc$6wIC$6{H.$
4344|Mottled Drywallow Crocolisk|38|39|0|||0|141!:s5j%;u5p%;[4T%;,4g%:`5t$:w6%$;%5y$:`6%$:z5p$<'6+$;76#$;r4p$;a4h$<'5T$;g5X$<.5X$;p5M$;r5?$;m4E$;T5:$;l4U$<$4f$;y4q$:b5e$;>5N$;K5?$;E5W$;G5G$;<5/$;l4c$;j4s$:t5?$:i5J$:}5'$:v52$;<4y$;15#$;E4q$;{5H$;{4M$<)4V$;$5L$:}5Y$:l5T$:c5+$<%5w$<'5d$;l6*$;o5z$;e56$;Y5_$;f5C$;^5>$:y4`$:v4g$;L4C$
14233|Ripscale|37|37|4|||633|141!;84x$;&3s$
1150|River Crocolisk|30|31|0|||0|37!.?80%-^73%.@8B$-T7E$.&7w$-v7E$-w7W$-m7=$./8J$.'8B$.78e$
1151|Saltwater Crocolisk|35|36|0|||0|37!.+;t$-o;E$-1:c$-*:Z$-=:^$-D:c$+L8J$-#9r$-2:O$,{:S$,m9M$,k9^$,P95$
1082|Sawtooth Crocolisk|38|39|0|||0|38!1;.O%19.A%2o->$2t-J$3'-K$3&-=$2?-q$2E-w$23.-$2>.'$1S.G$1Y.>$1c.7$1I.>$1^.P$1q.P$1u.F$2#.o$2..J$25.>$2$.<$1n.t$1t.W$
1087|Sawtooth Snapper|41|42|0|||0|38!3J,}$/C-:$/B-+$/T,R$3a-$$3E,k$2.,T$3),u$3.,{$2q-)$2o,u$3)-,$2b,u$26,B$2C,X$2o,d$2n,D$3&,O$2S,m$2L,u$2`,c$2D,k$2<,b$29,P$2%,>$/M-%$/O,f$/@,l$/D,Y$/C,t$32,X$2U,Y$1:,A$0s,Q$0y,I$
3581|Sewer Beast|50|50|4|a||1453|301!6d9b$6*9b$6x:?$6L:x$5q;'$5e:?$
1152|Snapjaw Crocolisk|35|36|0|||0|37!,k7,$-#7.$,c7H$,R7A$-275$-47G$-47'$,<7L$+K7Q$+P7^$,y7=$-D7F$+C7g$+p7V$+X7D$+r7A$,$7@$+f7A$,?77$,Z77$,c7.$,f6z$+n7L$+c7Y$-=6v$-E7$$-K7.$
24138|Tamed Amani Crocolisk|70|70|1|||0|D568!2
1400|Wetlands Crocolisk|23|24|0|||0|40!DV4z%De5&%F.28%DN4j$DD4w$DE4c$Du5)$Fh2`$FS1v$Fo38$DU50$FM32$F[2v$FB2($Ff2p$Fi2y$Fc2E$Fv4^$FK3C$F61N$F>1e$D`53$FZ2V$Ff39$FN1Z$FZ3:$Fn4<$Fn3.$F`3/$FU3($Fo2g$Fj3n$EJ46$F'1i$F.1z$F@2[$FC2>$FE3e$FL2y$FN2R$FL2k$FP2J$FU4E$F[4<$F72E$Fy3J$Fx3u$Fs3b$Fk4o$
1084|Young Sawtooth Crocolisk|35|36|0|||0|38!2$0$$2,/_$2.0*$28/z$2$/q$2/0@$25/9$22/M$1p0E$1^/u$2#0E$2;/i$1>07$1M/S$1K/g$1I0>$1P0H$1?0$$1;0.$1g0M$
1417|Young Wetlands Crocolisk|21|22|0|||0|40!C9/J&C9/a%Ce/g%FE0s%C&/`%Dw0<%D^0*%D./u%E84y%F11,%CD/Q$D^5[$CR/O$CR/X$C)/t$D95O$FN0i$E00O$C;/a$F@0z$FI1=$F#0y$F<1:$Di/}$D,0&$Cy0,$FD3v$F,2L$EJ4b$D</o$E84n$F83u$F+3n$Dh04$DN/w$EY0y$E80L$E(06$FD1'$EB0e$F62m$Ev10$En1'$F.2_$Es3Z$F.3*$En3w$Et3j$F,2u$Ec4+$E)5$$Ds5%$Dh5N$Do5F$EF4r$F%16$F<3m$FE4)$E}30$Dt5P$
15043|Zulian Crocolisk|59|60|1|||0|D309!61
#39|Devilsaur|Ability_Hunter_Pet_Devilsaur|0|1|55499|1
6498|Devilsaur|54|55|1|a||0|201!387b$3,8_$0<9F$0G9r$3$<7$4$;q$
6499|Ironhide Devilsaur|54|56|1|b||0|201!387b$3,8_$0<9F$0G9r$3$<7$4$;q$
27483|King Dred|76|76|1|e||0|D600!1
32485|King Krush|75|75|2|g||480|493!5*Es$8TE`$9gG_$
6584|King Mosh|60|60|2|e||720|201!3&;k$
6500|Tyrant Devilsaur|54|55|1|e||0|201!387b$3,8_$0<9F$0G9r$3$<7$4$;q$
20931|Tyrantus|71|71|0|b||0|479!BRU5$
#30|Dragonhawk|Ability_Hunter_Pet_DragonHawk|2|0|55485|35
18155|Bloodfalcon|69|69|1|||0|D553!6
15650|Crazed Dragonhawk|7|8|0|||0|462!MX6}&M_6K%M97%%L)<P%Ks;g%Mz:h$N.:v$N7;$$N:;6$NB;`$NB;g$NA;w$N4;h$MG;F$Mg:e$N%8Z$Mr7w$Mw7X$Mq7A$M@7?$M;7H$Mm6b$N&6L$N06[$Mx6K$OU6B$OC6'$Oe6@$Oh67$Ou6A$N{5r$Mp6<$Mm6G$Mk6/$Mh6'$M_6p$Mp7-$M47/$M=75$M36g$M'6{$M46W$M$6U$L{6E$LW6h$Ll6o$K?6_$K<6Q$K_7A$LI78$LT7Q$Lu7L$Lj7p$LK7n$Ls8*$Lb88$LJ8B$Lu:)$Lr9P$Lu:7$
20502|Eclipsion Dragonhawk|67|68|0|||0|473!(#Py%'mQB%'3Qj%'%Qn%'NQu%(7Pa$(8P}$(0Pj$(+Pr$(:Pq$(7Q2$'pQ+$(*Q;$'yQ7$'lQ_$'bQN$'mQP$'jQI$'bQ8$'_Q1$'OQ3$'MQA$'JQS$'6Q6$',Q7$'5QH$&rQM$'RQb$'hQf$'_Qn$
15649|Feral Dragonhawk Hatchling|5|6|0|||0|462!NK8,$NN7}$NW8^$NW9M$PW9b$PN9l$NX9`$NP9w$NW9s$N>9{$N19i$N79K$N$9s$Mr9O$Mo9s$Mw9{$Mp:)$N%:&$N.:/$NG:9$NA:A$NK:J$N9:K$N&:;$NB:O$NO9V$NF9?$N+9F$N?8b$NY7Q$MT9U$MM9?$MM9_$M;9@$M79H$M,9<$MD9[$MK:*$MK:6$MT:>$ML:I$MT:#$N/9y$N?9i$NP9G$NN8g$N18[$N@8S$NH8M$PZ98$
20039|Phoenix-Hawk|72|72|1|||0|D550!4
20038|Phoenix-Hawk Hatchling|70|70|1|||0|D550!12
#9|Gorilla|Ability_Hunter_Pet_Gorilla|1|0|26090|56
1557|Elder Mistvale Gorilla|40|41|0|d||0|37!'<8I%'58R%'Y8S%'g8D$'z8w$'P8;$'F8A$'/8Z$'&8g$'>8k$'G8v$'98d$'/8n$'89%$'+8z$(=8f$('9%$'j8Q$'?8Z$'L8Z$'F8c$'O8K$'F8S$(*8m$(18f$
5260|Groddoc Ape|42|43|0|e||0|121!7>A:%82B#%7jAJ%7nAa%7rB=$9%>b$7pB'$8TB@$8[B+$8d>z$8w?z$7cAC$8YB6$7kB-$7pAm$8LAx$8MB%$8fB-$8:B0$8(As$80Av$7aAo$
5262|Groddoc Thunderer|49|50|0|e||0|121!;qD:%;6Cl%>;Dz%=*EI$=3DS$<rDm$=bE=$<_Di$>4DX$<XD;$<xE4$<gDv$=@EU$=-Df$<sDH$<GDp$<$CQ$>bDm$>XE-$<OE#$;pCR$<)CK$<dF$$<eE4$<OD7$;MCI$=RE@$=UE7$;MCY$;WCQ$<YE@$
28096|Hardknuckle Charger|76|77|0|b||0|493!5uCv&6/Dw%6#D[%5uD)%6/DE$5}D@$6(DM$5}D&$6OE/$6CD{$6KD{$6*CZ$64CU$6-Cm$6(CO$5mC^$
28098|Hardknuckle Forager|76|76|0|d||0|493!61Di,60CD)5{E/)65D1&5bE?%5fE8%6>C}%5IFH$5KFS$5NF$$5KF4$5bEI$5BF$$5QE:$5wEH$5HF>$5rDB$5uE<$
28213|Hardknuckle Matriarch|77|77|0|e||0|493!5nCt$
1114|Jungle Thunderer|37|38|0|b||0|37!+%5c$*d5k$,B7'$+q6x$*t64$+U6_$+-62$,$6T$+L6f$+26:$*u6Q$*l6*$*m5t$*w5l$+45b$+T6p$+K6y$+e6:$+n6g$,/6m$+y6m$,&6x$,17&$,177$+B5s$+E5b$+h6L$+x6L$+o6D$+u76$+o6S$+p70$+45t$+z7%$+C7%$+U7%$*e6U$*s6C$*}5r$*c5{$++6B$
1559|King Mukla|42|42|0|m||0|37!%274$
14491|Kurmokk|42|42|4|e||2133|37!(L84$'49#$')8l$';8l$':8P$'a8T$'a8?$'q8=$'m7y$'g7g$'L8#$
1108|Mistvale Gorilla|32|33|0|d||0|37!-;7m%-<7}$-27P$-+7W$-F7`$-;7W$-+7z$-+7j$-17q$-37d$
1558|Silverback Patriarch|42|43|0|m||0|37!'d84%'[88$'y7g$'j7s$'k7i$'h8$$'W8&$((7g$
2521|Skymane Gorilla|41|41|0|b||0|37!%z7<$%s7%$%t7.$%c7>$%V7?$%f77$%c7%$$o7Q$%G75$%k7O$%E7?$%O7%$%U75$%27=$%@7%$$p7?$%/7%$%&7.$$v7W$
9622|U'cha|55|55|0|e||0|201!4a8A$
6585|Uhk'loc|52|53|4|a||120|201!4`8>$
6514|Un'Goro Gorilla|50|51|0|m||0|201!4[8@%4T8R$4S8=$4K88$4J8A$438v$4E8p$4F8^$4L8V$
6513|Un'Goro Stomper|51|52|0|m||0|201!4@89$4R8X$4=8p$4B8x$4<9&$4E91$4B8H$
6516|Un'Goro Thunderer|52|53|0|m||0|201!4U8=%4N8K%4H8h%4D8<$4F8E$4A8S$
#25|Hyena|Ability_Hunter_Pet_Hyena|0|0|53575|1
5426|Blisterpaw Hyena|44|45|0|||0|161!0b4_%.v3c%.[23$.12w$..2%$0:4O$/a5W$/J5l$136C$1G5{$1@5B$0D3c$/k4$$-{1o$-S3?$-f4O$.V1m$044?$0y5y$1$5X$0%5Z$1l4L$/e3v$/f40$0i4E$/n3m$.K0q$.-1q$/13u$.B24$/s1J$/S5Y$0n6#$/J5}$0{63$/65{$1e4D$0}5#$1@58$125K$1/5%$0@4w$/(4.$.32D$.;2A$-w1L$.Y2z$0D2W$/22U$061[$1@6I$125g$/w3t$0<3^$.>3P$.h3O$0F1^$071($0z5:$0W2N$
4688|Bonepaw Hyena|33|35|0|b||0|101!A^E>(DJC('E:D$&E?D.$DMC/$
4250|Galak Packhound|24|24|0|b||0|61!8.9v&
14228|Giggler|34|34|4|a||780|101!E@B3$
12418|Gordok Hyena|52|54|0|h||0|121!;hA>%:,A@$9rA3$;'@u$9{BJ$;PA.$;sAA$;BA.$:&Ai$:0B)$:oA6$9l@l$
13036|Gordok Mastiff|57|59|0|h||0|D429!68
4127|Hecklefang Hyena|15|16|0|h||0|11!D+8k%C%8&%BL5o%G&9>%By7X%Bs89%E/9>$GP8Q$IH3P$Hf5}$GW4_$IZ32$G>94$G-8k$GY4E$Hf5b$C@8{$IM3d$Es3C$Ge59$I05b$Ec3F$G-96$F&9N$HI6B$I65G$Gg5/$BD5n$C)4=$HU6J$Hz5u$GV4x$D<4)$ES3I$J53#$H^5b$H-57$Hn5i$C(3o$C+3Z$Fg9j$Dx9a$GW8W$D79&$Hl5W$G{4w$Bv8K$CJ79$G&9O$E_9B$Fm9O$Gk4s$C84p$FB9V$C+8y$C78[$D-9'$F:9V$BM5w$Dq9X$
4129|Hecklefang Snarler|18|19|0|h||0|11!B68U%@N8($Am7j$@38}$@t8_$@X77$B<8l$@m8w$B-7z$B-8y$BI9#$?f6w$Av7j$B%8&$B=8v$@O7,$A[8B$B>7j$BP8C$@'9,$Ak88$AZ8,$BE8T$@?6y$@y8U$A%8B$@H7y$
4128|Hecklefang Stalker|22|23|0|h||0|11!<P70%;w7'%;r7B%<k7R$<k8b$<y7`$;p8f$<{7i$<d8j$<b8X$=+7h$<?7-$<P8C$<t7q$<c8O$<h8A$<F8l$<g7a$<;8C$<C8X$<.8J$<D8A$<78L$;w8G$<W7W$;U7p$;N7{$;E8*$;g7}$;J7l$;T8+$<87r$;T7Q$;m7O$
4316|Kolkar Packhound|13|13|0|i||0|11!Bx7M%BN6<$C%6#$Bq5'$C#8)$B>5H$Bs5r$BP6D$C=5,$B35P$C86+$CZ68$
4662|Magram Bonepaw|37|38|0|a||0|101!A/@i%A5A_%ATA%%
8208|Murderous Blisterpaw|43|43|4|i||165|161!1L3-$
27329|Onslaught Bloodhound|71|72|0|b||0|488!3)4x&3>5B$2z4s$2r5>$2e5-$2e5B$3559$3B5)$3#5H$2[4o$
4248|Pesterhide Hyena|26|27|0|f||0|61!8f86%8w9I%6}8-%7?8l$9)9g$8R9X$7P9<$8I7{$6`8<$6p8$$7h98$8j8E$7A8/$8d99$6o8Q$6s8i$6w8F$7.8h$6x8^$6y9&$7%8f$8z9>$8z9d$8q9<$6I7Z$6W7h$8m9W$7-89$6b6m$7%8?$7A9X$7F8A$7O9b$8+9s$8(9{$7u9C$7p:*$8.9X$7u91$7b9u$7X9c$6J6Y$6f6`$
4249|Pesterhide Snarler|28|29|0|f||0|61!9u;8%9U:Q%:L;T$705H$734^$7H4s$7*4R$6R4j$:0;+$:';#$:?;/$7B6-$9w;O$7$4I$6}4?$6z4X$7&4h$6b6%$6o4_$9K;<$6K4;$8E:'$644e$6K57$6)4L$664}$6h5>$6Y55$8`:k$8L:8$8G:G$6+46$6I5G$9+;8$
5427|Rabid Blisterpaw|47|48|0|i||0|161!-$5}%,s6+%/;4_%/94n%-36[$.N7w$+o4o$0&5'$/l3N$,s5}$,67K$+N6v$/[4L$/K4q$.%6g$-p6x$-f75$,h3c$,^7?$+m4-$,&4;$+`6h$-D6h$,E5{$,X5x$/F5H$/B3u$0%4a$/14p$-L5N$/B4U$.P77$,W4/$,n7,$+p4_$..7;$-S6a$/x5H$/,4z$-y6x$.z4p$.B7?$+`7O$+r5h$,m6C$/D3B$/M5&$/[4v$/(4q$-L50$.r7F$..7&$-#6v$-v5n$-N7)$,&6U$,V4B$,i49$-u6B$/44z$
4690|Rabid Bonepaw|36|38|0|b||0|101!CwC0(D8Dv(
8300|Ravage|51|51|4|f||840|19!.^0H%.X/'%.g/5$.o0C$.f0C$._0=$.Z02$.h00$.a0#$.i/'$.b.w$.k.w$
4304|Scarlet Tracking Hound|33|33|1|e||0|D189!7
5985|Snickerfang Hyena|49|50|0|a||0|19!.M/u%-E/k$.W/d$.r0O$.j0E$.b0,$.c/v$.?/T$
5829|Snort the Heckler|17|17|4|f||331|11!Fn9W$
5425|Starving Blisterpaw|41|42|0|i||0|161!1R3;%2.3d$1t1U$1W3#$245&$1y0Q$2a27$2I2U$2,6T$2,4`$1p6D$2b2w$2/4/$2R4c$1M5I$2[2F$1>32$2D3u$1v6#$2.4I$123c$2M21$0i2a$2-1F$1'3`$3%1($1[30$1v4p$2a4B$2)6E$0x2f$2O4k$2s4e$2,4k$1j6R$2M1x$1[4+$2P2r$2L4-$2s1y$3018$2P2F$1T1p$1a2S$1l2G$1D2g$1h2%$1R24$0w2F$1/30$1{4;$2A4S$2@4p$2<50$1^3t$295n$2M5P$1x3u$2;3e$2q5X$
4689|Starving Bonepaw|30|32|0|b||0|101!EMA((FDBn'FLBn$
5984|Starving Snickerfang|45|46|0|a||0|19!/t/J$/K00$/u0H$/Q07$/s03$/8/x$/h08$/a0A$/_0K$/F0X$
4548|Steelsnap|30|30|0|i||0|61!9W:R$
27294|Tundra Scavenger|72|73|0|b||0|488!3n80%0>7^%36;r%2h<<%018F%308O%2$:/%0^7S%0Q7T%0w::%218A%2@8W%1B:.%3:7&%3u;e%2;<:%36;f$3{6c$3j6x$3i;i$1#7;$1p<'$0,7a$/s7R$1B<'$1&7M$2b<J$2T<S$2L<c$
#37|Moth|Ability_Hunter_Pet_Moth|0|0|52016|60
25498|Aspatha the Broodmother|71|71|0|a||0|486!.gH}$
25464|Bloodspore Moth|68|69|0|e||0|486!.oI*(-pIg%/SHX%.8HX%.EIi%./Ih%.qH{%.zI:%._Hz%.nHO%/=H[%/LH<%-kIM$.FIO$.>II$-zIc$-wIM$-mIW$.NHM$.ZHP$.EHW$-}H?$.=IX$.5I^$.MIZ$.=Ir$.BHD$.rI=$.wI&$/bH-$/)H5$.PIH$.WIS$.zHC$/mHL$/2HO$/iH[$/[HE$/IH6$/NH)$/<H:$/PH_$/AHM$/0H_$/hIH$/_I4$/LIA$/CI)$/BI=$/9ID$.SHT$
17349|Blue Flutterer|9|11|0|f||0|476!-;)^$,L*X$,`*h$
27421|Fern Feeder Moth|73|73|0|h||0|490!3s-@&3-,h%3-,Q%4?-H%46-[%3{-W%3x-{%4)-o%39,w%3t-p%3E.*%2o.T%33,a$3&,g$2x,o$37,n$4&.$$45-E$4;-u$46.%$3k-1$3c-4$3`-&$3G-2$3h-o$41-y$3c..$3h->$2a.3$2x.S$
21839|Mature Silkwing|65|66|0|h||0|475!8mZB%:2Zb$9kZb$9^Ze$9BZf$9-Z>$8qZJ$97ZG$9FZY$9hZk$9dZQ$9xZf$9iZF$:>ZV$9MZ6$
17350|Royal Blue Flutterer|14|16|0|f||0|476!/q+d%/2,u%.e,/%0F,+$0<,E$/4,m$/9-8$.q,d$.i,f$.e,L$.C+y$.>,4$.N,N$.',+$
18469|Royal Teromoth|63|64|0|h||0|478!-rW-%,EV0$,YV'$-xV$$-mV3$-9VE$,xVH$-$Vc$-'W)$,aWH$,sWY$,FWg$,/WY$-$X,$-'X:$,tW{$-&Wu$-BX($-LXT$-ZX8$-_X+$-vWJ$-SV{$-_Vv$-KW4$-bVJ$-lVd$.XWN$-{X6$,o[_$,c[h$-,[i$-F^'$-2[b$-4[N$
20611|Shimmerwing Moth|68|69|0|f||0|479!=mTZ&>)UU&=MU8$=fUH$=`Tp$=qU&$>>Tt$>)Td$>EU5$
18468|Teromoth|62|63|0|n||0|478!.5Yd&-lZH%-kYI%.+Z,%.-Zu%0K^2$-UY2$-gZ-$-vZ:$-mYe$-xYj$-rY<$.,YF$.+Y=$./YV$.-Z#$.>Yy$.5Yv$.&Yr$.EYn$.5Z6$.5Z,$.>Z.$.5ZA$.8ZI$.#Z_$.7Zd$.([&$.AZH$.IZ8$.EZ'$.MY3$.aYW$.sYb$.sY5$/ZYW$/qYd$/tYr$/eZ)$
16520|Vale Moth|1|1|0|n||0|464!(f&J&(g%{&(J%2%(f%N%(o%Y%(l%i%(Y&6%(c&:%(s&=%(}&0%(p&3%)$%z%)(%a%'q&}$'i&o$($&p$'p&g$'[&p$'F&j$'Q&h$'g&_$'P&^$'I&V$'@&Z$'P&J$'E&L$'X&L$'I&>$'D&+$'?&1$'g%e$'y%I$(<%B$(P%5$(i%a$(_%b$(`%j$(G%z$($%t$(3&($'}&2$'s&<$(?&0$(P&2$([&J$(e&-$(y&)$)-&$$(_&'$(Y%t$(Q%t$)%%r$(v%l$)&%i$)-%u$(x%Y$)$%O$(R&E$'t&P$'y&^$
18437|Vicious Teromoth|62|63|0|e||0|478!//Ym%.VYf$.iYi$.ZYt$.dYp$.XZ1$.UZ@$.cZ=$/$ZH$.uZ;$.oYt$.yYj$
#34|Nether Ray|Ability_Hunter_Pet_NetherRay|2|0|53589|17
18285|"Count" Ungula|63|64|0|b||0|467!3rd}$
20196|Bloodthirsty Marshfang|61|62|0|f||0|467!54`b$4D`F$43`I$3t`d$43`z$4E`g$4T`i$4qa,$4Na:$2raE$2taj$4IaL$4La`$4gad$4Daj$4#ax$4)am$3mb.$3[b0$3ub6$3Sb7$39b,$3?b6$3.b&$4/bi$4#cA$3Ncv$3ccv$3[d$$3tcf$3odJ$4raP$4yaD$4nan$4@bW$4_d,$4qca$
21128|Coilfang Ray|64|64|1|f||0|D547!4
17731|Fen Ray|64|64|1|bf||0|D546!26
18130|Marshfang Ripper|60|61|0|g||0|467!52_K%19[E$1P[L$1S[=$3b^7$2P^H$10^Y$45`%$44_e$4T_p$4T_K$1_^P$3n^B$4#^1$3}[g$4+[_$4)[O$4V[i$4f[h$4g[W$4`[O$4q[M$5#[b$4`[=$4p[=$5$[N$5'[=$5/[6$5,^P$4z^C$56^m$5k^n$68^s$6'^x$6R^{$6F_C$6S_D$6S^J$6=[X$6@[=$5n[>$5X[<$4e^S$4h^?$4h^d$4D^S$43^b$4B_$$4W^s$4q_$$4y_:$5<_=$5@_L$5X_4$5a_J$5{_5$5k_S$5^_g$4X_?$4h_O$
18131|Marshfang Slicer|62|63|0|||0|467!4;ek%45ey%4cc}%3Pd/$3td.$41dG$3}dW$3YdG$3Rda$3Zdl$3ud`$3edq$4$dh$4)dr$4Cdy$3ldx$3ve*$4-e9$3les$3>f4$57dM$5,d6$5,d_$4ddR$5Hdy$46fO$44f-$4,fD$4#fe$3{fr$3mfg$3RfU$3Jg'$3Cfw$3.fi$2rg.$2gfz$~477!2kfh$
18880|Nether Ray|67|68|0|b||0|479!;tU.%=JX9$=}XJ$=,V=$=0W#$<lWZ$<IY?$=VWx$=VX/$;qW5$={WZ$;dVi$;pU>$<,U<$</US$=2U'$=fUq$=jV0$
21901|Netherskate|69|70|0|e||0|473!'GNL%+SMN$'_NU$'PNb$'=N($'CN3$
#11|Raptor|Ability_Hunter_Pet_Raptor|0|0|53582|1
20728|Bladespire Raptor|65|66|0|h||0|475!:mah%:tax$;)aZ$;HaV$;^aO$;Ra:$;@aD$;/a7$:yaK$:y`g$;O`N$;E`8$;<`H$
20729|Bladespire Ravager|67|67|1|b||0|475!>8^r%>G^2%>9^$%>N^`$>K^A$><[v$>+[i$
4357|Bloodfen Lashtail|38|39|0|e||0|141!:26T%:@6A%:@64%:46<%9r5Q$:C6P$9U66$9[6,$9a69$9r5c$9}5Z$:15l$
4351|Bloodfen Raptor|36|37|0|e||0|141!>x4&%?13t$?'3H$>u3o$?73{$>k3e$>z3u$>W3[$>c3n$?44:$>a3Q$>Y3L$>h4+$>_4N$?*4E$>}4/$
4356|Bloodfen Razormaw|39|39|0|e||0|141!:86C&:C6H%9Z6%$9j66$9J6+$9r6.$9i5U$9l5n$:56N$:-6%$:+6K$
4352|Bloodfen Screecher|36|37|0|e||0|141!?23a%>t42%?*3k$?73I$?#3b$>m3G$>`3z$>j3w$>T3R$?,4%$?14+$?,42$>j4C$?#4,$
3123|Bloodtalon Scythemaw|8|10|0|e||0|4!If2Q%Gu2[$Fg3%$Hr2z$Id02$F?3#$J@0-$JJ0&$JF0K$G#2p$Fg2^$HF2i$F02n$J&2A$Ip08$H&2j$Fu2o$JM0=$J0/q$JW0W$G^2d$Ik1{$H62t$J'0H$Ix2P$HL3#$Hw2t$J(0%$Ha2r$J40Z$I,2s$IP2+$J=0>$Gx3#$Gf2u$
3122|Bloodtalon Taillasher|6|8|0|e||0|4!I5/p%DX-w%H91f%G}1R$Gr1K$Fe2)$HF08$Fq2C$H52($Hd/}$FK2M$Bf.E$CW.?$Bn/H$B#/+$D2-w$C9./$Fw2Q$F}2@$Gy1)$F}1u$H,0o$HW0,$Hk/h$G,1i$I$/`$Bw..$C:.m$DR.)$D2.,$I@/c$Gz1:$H402$FY27$Gm2@$H22=$Gu0,$Gx0w$Hz/r$CG.`$CI.$$DL.1$By.l$D>.d$DP.@$B4.w$CW.4$D3.r$D_.8$Bj.2$CD/C$Fx21$Cn/3$C9/N$Ba/H$Ch/:$
3227|Corrupted Bloodtalon Scythemaw|10|11|0|h||0|4!F%2h$HM1o$I_2J$Ik2V$
22052|Daggermaw Blackhide|65|66|0|b||0|475!:.`x$:7`w$:k`t$;N`t$;k`P$;k`>$<#_{$<=`($<b_q$
20751|Daggermaw Lashtail|66|67|0|e||0|475!;*^C$;/^6$:u^A$;)^#$;A^.$;F^%$;K[I$;B[Q$:x[a$:d[V$:I[b$9{[W$9L[O$9A[L$95[5$
14232|Dart|38|38|4|i||300|141!>k4*$
3632|Deviate Creeper|15|16|0|j||0|11!Do8,%DG8/%DQ8&$Dg87$DP80$D^87$D:87$D?80$DH8%$DS8:$
3637|Deviate Guardian|18|19|1|f||0|D43!14
3636|Deviate Ravager|18|19|1|j||0|D43!16
3633|Deviate Slayer|16|17|0|f||0|11!Dk7l%Dr7e$Dn7^$Do7F$Dv7Y$Dc7<$Dm7<$Dt7N$Dy7E$DU7A$DQ7Q$DR7h$Da7k$
3634|Deviate Stalker|15|15|0|d||0|11!Dw7_$DU7X$DY8?$DD8($
26641|Drakkari Gutripper|74|74|1|g||0|D600!6
26628|Drakkari Scytheclaw|74|74|1|b||0|D600!3
29698|Drakuru Raptor|74|75|0|bf||0|496!6c2W$533r$5;3{$573;$5:3.$532X$583%$5:2c$5s2k$5f2f$6N3H$6A2v$
1019|Elder Razormaw|29|29|0|i||0|40!FH.}&FM//%FK/:%F^/$%Gc2e%GN2N$Fi/6$Fd/*$Fd.y$FQ.t$GW2R$GX2`$Gh38$FB/($Gu3?$Gy36$
21124|Felsworn Daggermaw|67|68|0|g||0|475!={ZF%<*[1%<J[7$<[[D$<^[7$<k[P$<w[B$=*[,$=4[?$=NZs$=g[$$=qZx$=qZn$>%Z{$>+Z:$=hZI$=`ZV$=PZN$=,Zf$<}Zk$=9Z_$<b[&$<F[#$<5Zn$</Zv$;l[3$
23873|Goreclaw the Ravenous|39|39|0|b||0|141!:56H$
29334|Gundrak Raptor|76|77|0|df||0|496!:J*Q%:e*S%9>+`$97,%$9C+V$:D,f$;T,$$;J,J$;H,*$9`+@$9l+.$9&+w$:z,M$9n+F$:*+>$9D,6$:;*_$;9,R$9f,:$:y,c$9U,=$:3,c$:B,W$:`,f$:F+3$:I*s$
2561|Highland Fleshstalker|36|37|0|h||0|16!J=0d%I10}$I&0w$II12$I<1($I813$IM1+$IQ0{$Ix0i$J(0b$Iz0H$Iz0Z$J(05$J&0B$J$0O$J90O$J90?$Ip0e$
1016|Highland Lashtail|24|25|0|i||0|40!G;3^&G*2Y%GA3X%G4/}$G./x$Fk0V$F10G$Fx0L$G20W$G+0K$G<2S$F{3%$GF3H$FT05$
1015|Highland Raptor|23|24|0|i||0|40!Fa0Q%FV0_$F&0O$FT0y$Fs0`$G$2O$Fi1@$F>0J$Fx1'$G,1&$G#0a$G-0l$F`11$G'2>$Fh0h$Fv0i$G'2`$G62N$G72>$G-2E$E}0G$
1018|Highland Razormaw|27|28|0|i||0|40!FC/F&Ez.y&FV.x%FA/1%FZ/<%Gf3C%F./6%Er.i%F4/)%GF3&%F+/=$Ey/>$FH/($FP/?$F`/+$Fg/.$FT/$$FQ/7$FM/L$FU/Q$Fb/K$Fa/S$F>/%$GX39$GL3'$
1017|Highland Scytheclaw|25|26|0|i||0|40!G02g'G90=%Fh0J%GH2j%G:05$G`3R$Fn0C$FL0V$G22t$GB2l$GY3[$GP3?$G63'$G?30$
2559|Highland Strider|30|31|0|h||0|16!M;2b%Ks3A%L'3g%Kj4+%Kn1Z%KL0=%KQ0F%L0.s%K:1Z%Ky0W%Ki/S%M83($MM2y$JI1g$K=0l$J419$K-.j$I71L$L/3+$Ka1e$KK1R$KN1i$KX1^$K`1O$K2.Z$LC0v$KC.;$IW1^$L42O$K>.m$M=2j$J;1*$KW3f$Kq3t$Ki3o$Kv4#$L(3u$L?3p$K{1J$Ko1H$Kq1@$Kz1)$L;3/$L23^$K}3X$IB1I$K,0i$M%3-$J[1f$L@.z$L-/`$K_0G$Lm.c$L:/,$Jm.{$K6/>$KA1v$K/1v$K51k$K41S$
2560|Highland Thrasher|33|34|0|i||0|16!KG3d%J11l%Iz1j%KO3y%J=2-%LE1{%Jk2P%Jn2i%L91f%Jv3a$Jt3u$JJ2B$Jo3k$J52^$J81^$K@3t$KG3W$K<3[$K#3Y$J72%$J-2)$J)1v$Iz0.$J*1g$J;2;$Is1^$Ix1s$L(2)$L02-$K:3M$LZ1i$L@1B$LF2.$J226$Jp2[$J5/K$KW3k$L%1y$L'1m$L92+$Kp1f$Ky1V$L21J$J[2T$J=2R$JS2U$J%2%$L/1z$L91[$L01f$L&1C$LY2($LY1^$JW0;$L:1+$Je0?$J)/n$Je2`$
687|Jungle Stalker|40|41|0|j||0|37!*D8o%){93%)M:E$)b9N$*(9`$*l8d$*X8@$*K8A$*:8f$*38m$)u8y$*,8k$*88w$){9($*l8T$*99+$*s8^$*)8u$)z9D$*09D$)k9E$*'9M$*19$$)N9[$)X9S$*'9=$)r9O$)=9`$)E9V$)79Y$)-:,$)E:?$),9r$)H9f$)7:C$);9t$)49j$)=:J$)>:9$)*:H$*U8b$
686|Lashtail Raptor|35|36|0|i||0|37!,J9(&,[7R%-#7N$,u7Z$,n7a$,%8,$,}7a$,.81$,@7U$+w7l$,v7h$,c7i$,97^$,/7W$,&7c$,@9.$,W9*$,O9&$,d8e$,l8m$,O8f$,@8f$,I8l$,H8[$,78K$,A8T$
1020|Mottled Raptor|22|23|0|j||0|40!E>4A&D;4N%E=3f%EY3l%D?4T$E04C$Dv4K$E$4O$D}4C$Df4W$Dq4b$E&48$Db4L$Dm4r$E[3O$E;4#$E>4,$E640$E-4h$EQ4$$EZ2o$EV3u$
1023|Mottled Razormaw|26|27|0|f||0|40!E?39%E(32%E03A%E037$E>3)$E93.$E(3@$
1021|Mottled Screecher|24|25|0|f||0|40!Dm4B&DS4J&E.4/&EM3^%ED3g%Dz4Q$D54H$DT4S$
1022|Mottled Scytheclaw|25|26|0|g||0|40!Dt3+&E$3'%E:3K$E-3X$Dw3A$EQ2}$EJ39$E/3Q$EP31$EB30$E02z$
6505|Ravasaur|48|49|0|j||0|201!0s8t%099(%038x%/n9'%0W97$/y9D$019M$079D$0(9G$1;8j$1?8_$0{8_$0B8h$/x8m$0*9/$/e9#$0%8b$0/8i$108K$178Q$0n8A$0y8I$1;8@$1A8G$0O8F$0V8_$0P8v$0L9'$0@9<$0q9.$0`9.$/o96$0G8G$0>8B$
6507|Ravasaur Hunter|49|50|0|j||0|201!2'8k$1v8n$1d8v$1d8m$1H8v$1K8g$258i$2.8W$1w8Q$2%8G$1d8<$2F8C$248P$2*84$1p8-$2$7r$1J8+$1Z83$1S8J$
6506|Ravasaur Runner|49|50|0|f||0|201!0k8Q%0$98$0=8d$0P8i$128m$1*8e$0+8o$0'9($/r98$0-8R$178e$0'8C$0K8F$0V8N$0F94$0896$0G9,$0u9%$0W9%$/v8w$
1140|Razormaw Matriarch|31|31|4|h||420|40!F^.}$
14821|Razzashi Raptor|60|60|1|e||0|D309!32
1353|Sarltooth|29|29|0|f||0|40!Dt3=$
20634|Scythetooth Raptor|68|69|0|h||0|479!A}U+%BNTt%B.Tq%B7Th%B0U+$B8U0$B9U?$B4UI$BCUB$BDT}$BUT}$BaU'$BUU.$
685|Stranglethorn Raptor|33|34|0|i||0|37!-B:8&-G:2%-J:?$-=9`$-29i$-89t$-F9y$-C9l$-I9^$-29Z$-V9V$
3254|Sunscale Lashtail|11|13|0|j||0|11!Dg65&FQ7D%GO6V%Fg6`%F^5d%F97N%H?7c$F+7_$E-6z$Dh6<$
3255|Sunscale Screecher|13|15|0|j||0|11!C:5o%HS63%D04w%D$4o%F29,$E&9{$G/9E$Fp4&$H/5/$HV6=$Gc4N$B<4`$BV5E$H94p$F-3O$HE4-$G=8n$FZ3w$Gg44$IM5e$G{5m$Gc4@$I.4z$HK4g$HR4`$FL9r$D65e$I05p$C13e$Bh4O$B+3a$HK4B$HE49$F39E$G$5O$H:6*$IW5Y$BU43$BN4($C38^$C78m$Hl5($Hs4g$H^4x$I'4N$Hm4,$D_8z$Da8T$G?8w$GP8m$DD55$B23t$B-62$HZ4f$Hf4n$I(4>$H54?$F*8a$G69d$Dj9G$
3256|Sunscale Scytheclaw|16|18|0|j||0|11!@v5%&@c4n&B96;&@^5#%Du4+%BX8_%B06B%AQ3u%AC6R%@k4y%@g4e%A-5#%Hw7V$H58)$H^3v$It4C$IF4'$IF44$I_45$It4m$F2:/$EU;%$Em:Z$Ey:d$AH4)$H68v$G}8m$Gt8f$H+94$HY7b$I}5F$Ir4K$IP4j$F%:s$Ar6N$HB8U$H182$DT3m$Dx3s$Ia4`$AY6Q$B86x$B=7b$H@8f$H;8@$Db3y$AA5H$B,7V$B@7%$Bg8l$A06p$Bh7s$B`84$BZ8,$B#7R$AU78$Bk7a$B/6}$A:64$BU8J$
5842|Takk the Leaper|19|19|2|d||720|11!IN4;$
730|Tethis|43|43|0|f||0|37!)s9G$
6508|Venomhide Ravasaur|50|51|0|b||0|201!1m7{%2&7y%2E8*$2%8e$1n8u$2%8x$1n83$2<8Z$2.8e$2+8X$1q8G$1[8@$1j8B$2.8M$1u8($2,8D$2$8-$1R88$1B8*$197{$
854|Young Jungle Stalker|36|37|0|g||0|37!*28m%)u8x$)}9'$
856|Young Lashtail Raptor|33|34|0|e||0|37!,L9)$
855|Young Stranglethorn Raptor|30|31|0|i||0|37!-A:8%-C:.$
#31|Ravager|Ability_Hunter_Pet_Ravager|2|0|53562|1
17525|Bloodmyst Hatchling|10|11|0|g||0|476!,Q)X(,J)a',Z)L',>*g',`)T&,a);&,>*[&,O*h&,A)i%,R)f%,f)E%,v);%-#)6%,G*m%,Y*e%,d*g%,:)s$,G*T$,X)`$,l)>$,n)O$,k)6$,y)>$,y)F$-*)>$,5*Q$,F*^$,R*Y$,Y*[$,k*U$,V*u$,e*t$,t*b$,B*x$,L*{$,7*j$,6*u$,.*b$
17527|Enraged Ravager|16|17|0|g||0|476!-m-3%./-%%.r-Y%/(-j%.u,g%.Y-O%.R-;%-U-H%.6-3$.{-g$.s-N$.+-m$/a-`$.k-Q$/&-`$/'-t$.f-t$.K-c$.K-E$.J-3$00.K$0*.X$0#.I$/k.I$/j.7$/V.,$/E.%$/9-z$.x-q$/P-{$/8-o$/3-T$/2-<$.r.($.q-i$.r-B$.{-4$.w,y$.b-j$.[-4$.a-'$.[,u$.D-9$.W-($.B-'$.?,v$.S,x$.L,j$.?-b$.>-U$.:-M$.7-=$.*-z$-y-s$-}-i$.$-R$.)-K$.,-?$.%-$$.#,o$
23326|Nethermine Ravager|70|70|0|i||0|473!%oNW&%aM>&%xNM%&'N6%&#N(%%{Mt%&(MY%%mMW%%^M6%%OM*%%?M5%&,N,%%kNe$&6N;$%xMg$%`M,$%hM7$%<M<$%pMI$%vM[$&*NI$%wN[$
16934|Quillfang Ravager|62|63|0|g||0|465!1eY5$1@Y=$1fYA$1qY'$1nY>$21Y2$
19189|Quillfang Skitterer|60|62|0|||0|465!1OY1%1aY*%1@Y($1SY($1_Y;$1[YC$1pY,$1zY1$1oY9$1{Y;$1uYD$2+YF$2)Y?$27Y>$29Y5$2?Y;$
17199|Ravager Specimen|9|10|0|i||0|464!+;(m&++(^&*B(K&+<(v%*m(f%*I([%*Y([%*Y(R%*B(d%+4(u$+;([$+4(e$+$(e$+#(m$+#(Z$+,(u$+,(m$*u(m$*u([$*}(R$*m([$*m(J$*d(e$*d(R$*d(m$*m(m$*m(R$*d(Z$*Q([$*I(S$*J(m$*I(C$*Q(d$
16932|Razorfang Hatchling|59|60|0|||0|465!0&VU'/3Wa'/mVp&/DW'&00VD%/wV<%/uVZ%/RVn%/LVv%/VW(%/RW7%/;WI%0$VD$/oVC$0,VJ$/tVK$/mVS$/fVV$/_V_$/dVv$/uVs$/eW'$/_W-$/<W4$/UW@$/;WA$/ZWE$/3WO$/LWX$~478!/-Wb$
16933|Razorfang Ravager|61|61|0|i||0|465!/YWD%0.VC$/pVA$/rVs$/PVl$/FV{$/gW($/?W%$/MWY$/3WK$/0WS$
22123|Rip-Blade Ravager|63|63|0|ij||0|475!9P^x%:%^a%9h^u%:/^w%9=^t$9<^j$9W^w$9b^f$9`^t$9o^c$9p^{$9x^u$:$_%$9z_.$:/_($>7Zb$
19349|Thornfang Ravager|62|63|0|j||0|465!2}[*%3(Zz%2xZj$3'ZU$2wZt$2lZ}$3/[+$2}[2$3>['$3J[-$3)[A$3J[>$3P[C$3I[P$3C[l$3TZw$3N[#$3RZe$3[Z[$3gZc$
19350|Thornfang Venomspitter|62|63|0|||0|465!33Zb%2sZh$2lZq$3'Zw$3-[,$36Zl$32[5$3;[<$3F[3$3,[C$3J[D$3<[Q$3J[Y$3B[W$35[e$3E[e$3YZs$3SZl$
#43|Rhino|Ability_Hunter_Pet_Rhino|1|1|57393|60
30445|Ice Steppe Bull|78|79|0|ad||0|495!;p4d$<>6%$<W5&$<s6$$<64f$
29469|Ice Steppe Rhino|78|79|0|a||0|495!<T5#(<K5.'<94H&<p6&$<,4_$;u4g$<06#$=,5O$;v5g$<m6-$<I63$<_60$<[4W$<{55$;{5$$;i4;$;s4F$<.51$;}4q$
32361|Icehorn|71|71|4|a||480|486!1EBv$01By$0/Cf$
30447|Romping Rhino|78|79|0|a||0|495!>T0X'>N1.$>=0W$=j0E$>'0?$
28009|Shardhorn Rhino|75|76|0|cf||0|493!8eH:%8TH9%7jIC%8@Hd%7ZG[$7<H5$77H?$7#He$7&H[$72IP$7jHq$7nI2$7RIH$8#I%$7AIF$7BI2$8ZHX$8`HF$8QHZ$8HHW$8-HL$7jGP$
25489|Wooly Rhino Bull|69|69|0|d||0|486!-RHv$-$Hk$-nHk$-:Ht$.-JB$-_J[$-gJK$-VHY$.HJL$-+I'$0^IG$0kIT$--I>$-KIG$-EJ3$-'J.$-&Ik$0XIg$
25488|Wooly Rhino Calf|67|67|0|c||0|486!-4JS'-fHi'-JI('-5I*'-+Hw'0eI7'0FIs'0GJ:'0SIr'-zJ>'-_JK'0cIG'-#J''-HI>'-.IA'-IIQ'-DIc'-FJ7'-.J9'--J)'-bHO'-.Iw',zIr',{Ih'-1Id'0OIe&0SIB&-QJm%-KJT%0hI`%0VIR%-EJm$-HJw$-NJL$-CJL$
25487|Wooly Rhino Matriarch|68|68|0|c||0|486!-*J(%-OJz$-GJN$-5JQ$-dHo$-HI,$-#Ig$-4I,$-,Hv$0eI5$0kIT$0GIy$0GJ9$0WIg$0NIr$.$JC$-[JR$0`IG$0TID$-II>$-1I;$-EIM$-DIg$-GJ8$-7J@$-^HQ$-.Ix$,{Is$-1Ij$0JIf$
#20|Scorpid|Ability_Hunter_Pet_Scorpid|1|0|55728|1
3126|Armored Scorpid|7|8|0|h||0|4!G{1$%H52o%Gy2z%HF1t$Gp3'$HM0'$FM28$Gv2p$Hi2-$H<1f$G+1p$IC/}$H52&$H)2T$Fl28$Id0M$H+1D$IA01$GU2`$F}2d$IP/w$H92_$HT/i$IN0l$G)1d$HW1-$Hf/v$Gy1;$F}29$Iq0f$IJ00$Hu/m$H*1;$H:08$Gb2D$GQ2y$GO24$Hb/j$I3/n$Fz1T$He/Z$Fi2%$I?/[$Gr0g$Gh2>$FU24$GF2g$G{04$H}1Y$Ib0n$G41d$Fn1t$GI2Q$G(2%$HP1V$Hn1Z$I./^$G-2F$Fq2L$Gj10$
8301|Clack the Reaver|53|53|4|m||840|19!.T03$.g09$.c0&$.a/r$.W/h$.g/[$.w/Y$/(/Z$/2/W$/-/N$.f/<$.k/6$.i/,$.i.}$.`/3$.d/G$.Y/_$
3125|Clattering Scorpid|5|6|0|n||0|4!D;0W&G)/r%D,0q%D`/}%G3/Z%E.0<%Df0<%G'/e$DT/m$Ec04$ER07$GD/m$GB/e$DS/u$DE0P$DT/_$Dn0@$DV0h$GN/f$F60h$GJ/J$FW/V$Fo/J$Fe0$$Fl/p$G5/I$DI/`$Dx08$DB0z$D[03$GH/_$Fz/g$Do0*$E<04$E{07$D20}$EC0W$DK0s$G'/L$G?/S$F20Y$Fb/f$FU0?$DO/f$G@/w$G7/n$DE0j$D=0s$F-0=$F<0E$Ff0>$DW/{$Dw0H$Fs0$$FL0J$G60%$FZ04$D40G$E70=$CY03$
7078|Cleft Scorpid|36|36|0|e||0|D70!30
3226|Corrupted Scorpid|10|11|0|b||0|4!Hd2v$Fk2x$J80b$
7405|Deadly Cleft Scorpid|37|38|0|e||0|D70!9
5823|Death Flayer|11|11|4|b||240|4!FR2a$
9695|Deathlash Scorpid|54|55|0|h||0|29!7{2A$9O3G$9P1a$7L1K$7A3&$7q2D$9J3S$7a20$9U17$9V2j$7G2y$8T1^$
9698|Firetail Scorpid|56|57|0|h||0|29!7{4p%7p58$7a5H$7{5-$7}5;$7c5@$
14476|Krellack|56|56|4|b||165|261!4M>x$
3281|Sarkoth|4|4|0|b||0|4!Dy2@$
21864|Scorchshell Pincer|68|69|0|b||0|473!+NN>%+SMT$+`Mj$+DMi$+LN&$+QN+$+UNE$
4697|Scorpashi Lasher|34|35|0|l||0|101!C/BN%BsAn$Bg@t$C0B9$CvDD$AJE1$BnA$$A[DR$B{AW$C&@q$AQD5$BhA7$BuDa$CaB#$CdD8$D?Dp$BQA'$D'@,$CQDU$B=@q$C`Be$CuBw$AUE=$Bk@_$B#AB$
4696|Scorpashi Snapper|30|31|0|l||0|101!EWAM%Dz@w%E{A%$EPAZ$E>@z$Dd?n$E%@d$EvC*$Dx@F$EQA$$EtAS$EHA_$EQ@h$E`Am$F4C+$F2AJ$FlBb$E.@V$EYAB$E0Az$Dz@Z$E9@n$EG@o$E#@$$Eh@z$DxA9$Dq@w$FRBt$DxBD$F*An$DWAs$E>A^$DmAu$Dg@5$G,C@$E7@P$EPB4$Di@%$FoCA$FYC)$E8@f$E*A7$D`?f$DhA^$FlBT$DnA9$G;CX$Do@>$EsAj$FSB&$DzAw$B@BH$E:B6$G6C&$EYA*$G/CQ$EuA8$Da@w$G&BT$F0B^$
4699|Scorpashi Venomlash|38|39|0|l||0|101!A^BN$@ED3$A'B5$@mFC$@cBy$?wCS$AcAp$@JBy$@%Cn$ABB*$ApB$$@FCy$@GBf$ATB5$@gF;$
22100|Scorpid Bonecrawler|64|65|0|k||0|478!)s^7%,'Zc$*k^G$*n^:$*k^T$*r^J$*t^R$+5^F$+)^1$+B^;$+V^?$+D^)$+N[r$+B[n$*}[p$*{^%$*q^+$*c[n$*J^&$*S^1$*/[}$*7^$$*%^+$+F[`$+U[<$+^[g$+_[,$+QZP$+`ZZ$+cZO$+oZT$+nZc$+JZ;$+GZ2$+bYr$
5424|Scorpid Dunestalker|46|47|0|k||0|161!.P6t$,k6u$.=4l$..2N$/03e$-T6R$.+5;$,{5F$-U6E$1>5Z$0&5y$1/5v$/n4M$/N3d$/o3@$.w4,$-z33$-e5}$-$4e$-35y$-q62$055q$1362$/n4[$/n4=$/:4Q$0#4@$/I3Q$,67-$+t7a$-o2E$-A5)$-w6Q$0y5l$055Q$/l5$$/}4M$/;4/$+p3d$,'4Z$,}6W$-x7q$-U3Q$.-2h$./1_$-556$0-5k$0F5Y$/?64$/X5j$/_6&$/[5($/[4d$/T3A$/^5:$.^4P$-f3?$-e3/$,}5W$.14o$
5422|Scorpid Hunter|40|41|0|k||0|161!1>3@$1T32$3*0v$1i3$$2=2I$2p1-$2%0A$2p0y$2n20$1r3w$1S2H$2'0L$2i2i$370O$1P3N$291t$2w2z$1h3e$2=0G$1z3d$2_3t$2;0v$2*17$2_2S$2^1($2<4,$1b2f$1v2_$1e1u$1P2%$1R2_$1W2j$1h25$122:$192G$102`$1$2U$112y$102k$2,3f$2=4$$1132$2(3u$
4140|Scorpid Reaver|31|32|0|e||0|61!5/3g%5N2H$6.24$5d2F$5}2=$6>2F$6w39$6^2y$6o2z$6P3#$6w3($6I1w$6^38$5V2z$6/1y$5`2y$5Q2i$5W3?$523o$6<3C$6D3@$5X3/$6Z3l$5k4+$6;3d$6M3p$6[3Q$5}3}$5F3S$613Q$5O3z$6K3d$
5423|Scorpid Tail Lasher|43|44|0|k||0|161!/z1j$/K2*$2a4^$1P5z$1k4^$1Q4y$0U4,$1Q4;$0533$/p2V$083?$2z6<$1C3P$0W3x$0l3?$0a3R$0V4<$0u4`$.p2v$0F24$1f64$2:6S$055J$0E4-$//2x$0#1X$1K5X$2b6S$2+60$1J4,$0<4_$0J1'$.q32$/:2U$2Q4*$3'6U$0u3A$050j$/;2G$/>2x$/N2Q$2b5W$2m4=$1w4G$154p$1-4M$0S5&$0x3t$1Q3v$0H2E$0E3D$0C4<$0}3W$0h49$0j5G$0619$0%0q$044q$0R2A$054,$
4139|Scorpid Terror|33|34|0|b||0|61!5R1w$4$2V$3v2J$5H1r$3h3U$5N1e$4T2-$4o3u$4X2G$5.3t$4^4$$513j$5%3m$5/2D$572<$4M3Z$
3124|Scorpid Worker|3|3|0|n||0|4!E=2F&EI2;%E^1E%E(2.%E818%EP1A%Dp2E%Ek1{%Dj2>%Ec1Q%EO2G%F#1w$El2-$DC1Z$Eb1v$E@1@$Ec1J$D;1l$E&2G$Dz2=$EO1I$EQ2O$DW2=$DV26$E)2=$DO1[$Eu2/$D;1v$Dp24$Dy25$Dy2F$EX24$EP2>$EA2<$Ed2$$EG2M$Eb1l$E623$E82<$E>24$EO24$Ec1Z$EZ1R$
5988|Scorpok Stinger|46|47|0|b||0|19!/y0*%/m/A$0,0A$/R/D$/H/M$/Z/F$/-/x$/*/j$/g0Q$/u0#$/j0/$/m08$/T0W$/J0K$/Z0'$/90O$/20W$
3250|Silithid Creeper|20|21|0|f||0|11!=g8B%=28P$=:95$=U7n$=n7=$=Y7H$=V7V$=j75$=E9,$=;8o$=h7X$=`95$=i9?$=+8o$=K8p$=_8k$=K96$=g8d$=m9$$=_7s$=F7m$=B8U$=;8I$=Z8H$
3252|Silithid Swarmer|21|22|0|f||0|11!=M7N%=_7>%=18?%==8X$=g7F$=@9?$=i8u$=A7U$=o9E$=290$=^7O$=[7d$=M7f$=J9.$=<9'$=T8u$=M9%$=[93$=R9-$=U9=$=i9-$=k8h$=d8Q$=/8n$=q8K$
11737|Stonelash Flayer|57|58|0|m||0|261!0FC#%0NBN%/pBq%0BBH%0}@H%0MB$%0XB,%0sAt%13>p%0'@a%0y@h%/V@i%0;A/%/N@g%05BV$0OBz$0_BY$0-BC$0RBd$0WA[$0IA[$0@Al$0PC4$0GB[$0*B4$0/Bi$/^Bk$0bBE$0uAb$0>B6$0=Bi$0gA0$0H>N$0fAg$/n@c$1(A<$0}A-$0sA:$0cAr$/qAP$0kB*$1,Aw$/rAg$0&Bs$0=>U$0(A6$1$?&$11?-$1(A[$/yAI$/hAJ$/eAT$/oAB$0c@w$/}@r$04A9$0/@j$0C@x$0zAS$0q@`$
11736|Stonelash Pincer|56|56|0|l||0|261!2fC'%2pAx%1N>g%1`AW%3bB-%3#Au%2NAo%2ZAe%35B#%1uA'%1d@-%26AU$2`By$1ZAe$1C?%$32C)$1dAf$2jBj$2_B`$1F?R$1NAq$2gBT$1X>t$2yC)$2/AJ$3kB@$1xAo$1l?x$3&BA$17?$$3EA}$2eBD$2rBq$1A?f$2xBw$18?H$1??N$3%Ah$3(B,$1BAO$1?A$$1RA[$2$Ag$1RA/$1a@w$3?Ao$1xAc$1CAF$13Am$1n?S$1R@y$1KAA$1I@=$1FAd$32B/$1v@6$13A6$1C@E$19@<$1M@,$
11735|Stonelash Scorpid|54|55|0|m||0|261!2y>?&3k>n%3Q>}%4D?9%4Z?l%4V?-%4#>}%3f?<%31>$$3j>d$3I>Z$3`>Y$3Q>k$3F=c$3S=W$4b@C$45AL$4>A^$3dB($40An$3eA[$3mAj$4MAS$3K>r$3n?*$3^Av$3PAp$3bAk$4%AV$3jAT$4L>t$4^>p$4c?B$4o?U$48?E$4&>_$31A4$3HA9$3QA8$2q@x$3(@y$3/@l$3'A2$3/A=$2Z>O$2U>G$2g?2$2X>l$2b?($2s?+$3&?6$3,>b$2l>c$4-?1$47?;$4<?$$3s?5$3I?Y$3B?S$4=@-$
7022|Venomlash Scorpid|37|38|1|b||0|D70!4
3127|Venomtail Scorpid|9|10|0|h||0|4!Ir2V%J.0%%J4/q$IR2%$Hl2{$F<3-$Fv2y$Hx2s$Ii2+$FU30$Fw3'$Ix2,$FV2i$IV2,$HS2o$IE2W$IX1`$JL0F$F)2s$F^2d$Im0#$Il2I$JL08$I/2u$Is0p$FW2u$FE2y$F:2s$JD0C$H@3*$I[24$Fg2q$HZ2w$F_3&$IZ2a$Iy29$IJ2N$E{3$$J*0D$JJ0%$
9691|Venomtip Scorpid|52|53|0|h||0|29!98/}$9G0($9?0/$8X/t$7q0B$9k0O$8R01$9F0D$7g0?$9$/p$7{0*$
5937|Vile Sting|35|35|2|m||720|61!523x$
#35|Serpent|Spell_Nature_GuardianWard|2|0|55557|1
19784|Coilskar Cobra|68|68|0|a||0|473!+gP_%+[PL%+xP<%,)P@%,:P#%,SP@%,CPP%,dPc%,-Pd%,BP8%,0PF%+?QX%+GQ^%+eQV%,$Qh%
5048|Deviate Adder|18|19|1|f||0|D43!8
5755|Deviate Viper|19|19|1|j||0|D43!8
28011|Emperor Cobra|75|76|0|c||0|493!7yE`'7CE=&6HEh%6&F^%7aEE%6.Er$64F)$5iF3$6$Ep$5bFB$5lF<$5}Ex$5qF.$6(FE$6%FS$6?Er$5_FT$5iG#$6MFb$6TEn$7DEo$7&G&$7$Fv$7=Dw$7%EM$6wE*$7&E.$79G/$61G1$6AG'$6EFr$6-G($5tG2$7oEF$77Ft$63Fo$5tFz$6$G0$7.Dz$8#F-$7iF.$7RFx$70G-$7'G9$7,FT$7BG8$7HGE$7@GR$78FV$7@Fw$7?Fb$7^E8$77Ey$7;E9$7LG1$7/Gh$6xEj$
5224|Murk Slitherer|45|46|0|f||0|38!1g-4$1n,z$1r-=$1h-'$1p-3$
5225|Murk Spitter|46|47|0|g||0|38!2%,x'1b-#$1y,m$
11372|Razzashi Adder|60|60|1|f||0|D309!36
11373|Razzashi Cobra|60|60|1|a||0|D309!4
11371|Razzashi Serpent|60|60|1|c||0|D309!42
7268|Sandfury Guardian|45|45|1|a||0|D209!4
28358|Venomtip|77|77|0|j||0|493!7^E8$
#41|Silithid|Ability_Hunter_Pet_Silithid|2|1|55509|17
5460|Centipaar Sandreaver|49|50|0|c||0|161!0@6d%/h7,$/S7($0*7.$016Q$/r6R$0P6g$
6582|Clutchmother Zavas|54|54|4|c||120|201!/V:E$
6553|Gorishi Reaver|51|53|0|c||0|201!/v:u%/[9a%/_:?%0G:Q$03:f$/v:J$/v:($0J:$$/`:t$0<:m$/f;%$/f9t$00:[$/m:V$0&:t$0O:e$/R9t$0+:&$/Y9V$/Z:/$/`:L$/U:Z$/L:V$/W:Q$0.:9$/T:B$/g:>$/r:9$/f:i$
8205|Haarka the Ravenous|50|50|4|c||165|161!,32v$
5454|Hazzali Sandreaver|49|50|0|c||0|161!,b25%,X2*$,52?$,h2K$,}2;$,Z2r$,%2y$,}2E$,D2k$,h2Z$,r2J$,k26$-%24$,k1}$,^2T$,B2E$,92S$
11723|Hive'Ashi Sandstalker|59|59|0|c||0|261!3p@/%4-A)$4(AC$4$@6$4NAD$4XA9$3Q@;$3L@^$4?@s$49@y$4R@U$3}@K$4iA5$4`@k$4@A&$
11730|Hive'Regal Ambusher|59|60|0|c||0|261!0[>b%0(>Z%0=@?$.v?x$/G@4$/p?K$/Z?)$0<?($/'?w$0l?1$/p?^$0,?3$/1?x$0T@F$/g?q$0Q>j$0G@%$.{?5$/.?%$.}?#$/;?1$/J?+$
11734|Hive'Regal Hive Lord|59|61|0|c||0|261!/D>z%.z?Q%0d>`$0r?C$/i?@$03?M$0E?-$0[?2$0o?x$0;?R$0i?Z$0W?j$/n?o$/.@-$0??g$/{?'$0G?=$0j>i$/H@-$/3?i$/p?*$/T?/$/e?2$04>q$0V>a$07>[$/a@4$.v@*$.n@,$0>?x$.j?'$/%>s$/+>y$/(?,$
15323|Hive'Zara Sandstalker|61|61|1|c||0|D509!9
15320|Hive'Zara Soldier|61|61|1|c||0|D509!9
11728|Hive'Zora Reaver|59|60|0|c||0|261!1NB}%1MAc$1[Bk$1AAZ$2GBh$1qB)$1GAm$1sBb$25B9$1CB[$1WBa$1cBt$1KB1$1'Bx$1#B@$1RAw$1;Ab$1DBh$1$Be$0kBv$1eB[$1sBi$1uBs$1BC($1#C3$1}C*$0}C$$15B'$
14473|Lapress|60|60|2|c||720|261!0A?K$
4132|Silithid Ravager|36|36|4|c||120|61!4E45$
8204|Soriid the Devourer|50|50|4|c||165|161!/{6b$
15233|Vekniss Guardian|61|61|1|c||0|D531!35
15230|Vekniss Warrior|61|61|1|c||0|D531!6
#3|Spider|Ability_Hunter_Pet_Spider|2|0|4167|1
11921|Besseleth|21|21|0|iC||0|81!Gz@#$
930|Black Widow Hatchling|24|25|0|d||0|34!0Y8A&1%8^%0d4$%0j4-%0h4G%0u8G%0l8C%0i8Z%1a87%1G80%0V7w%0S8;%0G8$%108Q$0N49$1i7}$0q4($064N$1'8F$0q8Y$0b8G$0_8&$0E7m$0N7m$1W8>$1W81$1a8,$1i8>$1:89$1'87$0s8*$0t8;$0z82$0Z84$0j81$1*8#$1*8-$0k4W$0_4P$0J4c$1A8S$
18983|Blackfang Tarantula|67|68|0|dC||0|D269!37
30206|Carrion Fleshstripper|76|77|0|dr||0|492P!8I8u%9=94%9T93$8R9.$8`8x$8d8o$8p9%$9,8z$9<8h$9E8{$9L9=$9.96$929'$8{92$8p97$9$9)$9<8y$9;9'$
1821|Carrion Lurker|52|53|0|dC||0|22!Se3m$UY3P$SB39$Se4#$S`34$U.3m$Tp3d$Sb3T$Tk46$U/4#$UH3R$UR4#$Ub3G$TM37$Uv3:$UQ3k$So3T$T_4L$Ty4$$V=3P$Th3l$U83c$U@3Z$SI3A$ST3Q$UZ3A$Ul3/$V*38$Tx3l$T#4,$U73t$
949|Carrion Recluse|25|26|0|g||0|34!1)9%$1I9($1;97$1G9D$149<$1T8r$
15975|Carrion Spinner|81|81|1|g||0|D533!18
4040|Cave Stalker|21|22|0|||0|40!D<1`&D%1N%D51G%D41l%D?1E$D111$D)18$D#1A$D31P$D=1<$C{1Z$Cw1d$
22044|Cavern Crawler|65|65|0|g||0|475!73`#'6r_h%6j_n%7'_o%7%_{%70_p%7R_t%7z_s%8._v%8#b5%7pbD%7kbR%7Hb[%7C_q$7=_u$7J_y$7K_n$7__m$7f_h$7k_q$7u_}$8%`'$80`$$88`$$84b3$8;b.$7qb;$7_bO$7SbQ$7<bh$
616|Chatter|23|23|4|cC||300|36!4l0Z%5@0Z$590e$5*0`$530Y$5.0J$4y0L$4a09$4f0C$4^0T$4t0X$4{0r$510f$
1184|Cliff Lurker|13|14|0|cC||0|35!>L.k%?J-f%>r.2%?Z-)$?W-3$>4.?$>9.+$>8-v$?Z-O$>w-f$?O-V$>I.a$>O/$$?S-B$
16170|Coldmist Stalker|70|70|1|||0|D532!10
16171|Coldmist Widow|71|71|1|||0|D532!10
14279|Creepthess|24|24|4|dC||1200|24!L[7n$
4412|Darkfang Creeper|37|38|0|iC||0|141!<K5#%:U3}%;A4d%==4`$;45d$;65s$;^5M$;K54$<?4q$<Y4h$<P4o$<24[$;t4R$;w5/$<,5G$<85w$;p5h$;V5r$:h58$;55>$;$5?$:l3n$<j5E$:T4+$:K4#$<w5^$=-5P$;<5Y$<`5w$<H5R$=s4P$<{4X$=e4Y$:m4$$<646$<=4<$<Z4C$<Q47$<f4C$<v4I$=)4S$;$5a$<A5Y$;<61$=N4[$==5'$<260$;V4x$;'4($;847$;g4}$;=58$;M5&$:K4w$
4414|Darkfang Venomspitter|36|37|0|iC||0|141!?53B$?63Y$=b3g$=D3Z$?:5t$?P5b$>l2l$=*2'$<z1y$=i28$=N3L$=:3H$<m2g$>^2M$>J2;$>*3n$<n1o$>/5($<z2O$>05J$>G3m$=y6+$={5W$
4378|Darkmist Recluse|36|37|0|||0|11!>d6_$>P6^$>S6T$~141!>N6C$>A6,$>O5}$
4379|Darkmist Silkspinner|36|37|0|g||0|141!>Q6K&>L6%&>L6=$>b66$>Z6@$>?6&$>P6+$>[5s$>Y63$>_6*$~11!>O6Z%>X6T$>_6_$>N6Q$
4376|Darkmist Spider|36|37|0|g||0|141!>W5}%>H6D$>Q6F$>46+$>O62$>?5{$>d6#$~11!>T6Q%>Z6c%>d6Z$
4380|Darkmist Widow|38|38|4|||60|11!>c6U$
26625|Darkweb Recluse|74|74|1|u||0|D600!5
18647|Deathskitter|64|64|1|iu||0|478!*WXb$
769|Deathstrike Tarantula|40|41|0|gC||0|38!1#.B'1$.(&0d.%%0q-y%0u.<%0}.6%0m-o%0`-f%/w,{%07-9%1+..$0o.,$/o-%$0A-$$/n,c$0;-X$0(,h$07-H$0x..$0i-L$0e-V$0d-A$0r-d$0,-,$0,-9$
4005|Deepmoss Creeper|16|17|0|gC||0|81!Gg?i&Go?[%Ge?G%G9>b%Gz?%$G*>5$H)?$$H0>i$F:>0$F0>=$Gi?W$Gf?6$Gk?&$GV?#$Ge>l$Gp>q$Fa=r$FX=`$
4007|Deepmoss Venomspitter|17|18|0|gC||0|81!G}?t&Gr?w&Ht>W&Gy?d%H&?n%I;>l%G}?Y%Gu?q%JX@I$JH@F$JQ@d$Jm?n$JH@`$Jw?w$J>@M$IT@%$JH@%$I>>V$I5>e$I0>[$IE?y$H{>m$Ht>h$I'?u$Jd@P$H,?r$I3?%$IO>e$IH>_$J[?k$I-?e$I`?m$Jr@,$K/@0$Ij?}$H_>g$Hk>a$H_>_$H}>W$I->K$I1>6$I6>P$I0?w$I,>s$
4006|Deepmoss Webspinner|19|20|0|gC||0|81!Jc<P%JS<p%J/<N%J+<Y%Jg<v%Jp<v%J8>z%H/?^%H6?j%J&<5$Jk<j$Iq<L$Ij<T$Ix<S$Iu<=$Ja<e$J?>q$Iz<c$J>>^$J<>i$J&<n$JL<m$JE<c$JX=*$JS>c$Is<^$Jl<[$JZ<X$JR<W$JS<c$H1?q$K#=Y$JZ=h$JZ=S$JR=M$JI>j$
15974|Dread Creeper|81|81|1|j||0|D533!18
18466|Dreadfang Lurker|63|64|0|||0|478!/*YK%0J[w$.RXE$-gY0$-NY&$-V[%$-sZx$-nZa$-yZb$-UZ8$-[Z-$-wYV$.$Yd$-aYK$-aYB$-zYG$.=Yc$.,ZV$.&ZP$.2ZF$.3Zm$.6[)$.<Z^$.EZc$.QYB$.tYH$.rYU$.qYa$/#Y=$/pZ/$
18467|Dreadfang Widow|64|65|0|||0|478!+EXB%)D`/%*XXO%*sXL%+$XH%+5Xa%,/Y>$,.Ya$,?[w$,9^$$,7^7$+M^}$+F_-$+>_3$+L_5$*P`?$*'`:$)_`&$)T`?$)M`6$):_r$).`7$)D_U$);_N$*@_&$*B_7$*9_;$*D_D$*J_>$*O^{$*S_C$*__3$*/_e$)s_`$*'_M$*1_z$)}_{$)Y_i$)X_U$)6^N$)-^B$(}^9$)6^5$))^.$)Z^I$)_^S$)&[r$(oY8$(gY+$(vXu$)4Xg$)4Xn$)5Y$$)aXc$)sXc$*#XU$*4XZ$*>XW$*mXT$*tXd$
2348|Elder Moss Creeper|26|27|0|cC||0|24!Ki5@%KL5>$Kp5C$Kr5V$L05R$Kk5Z$Kd5Q$L(5=$LO5'$Lm5i$L(4a$Ku4W$L$5m$L(4Q$Ll5x$M#63$L{5q$LH6$$L_5o$LA5j$Ky4f$Kw5)$L(5/$Lt5c$L356$
1195|Forest Lurker|10|11|0|cC||0|35!@`/i%?y0=%A?0?%@0/}%AG0F$A@0O$>M/S$@[/Z$@>0_$?>0G$?o0@$?d0F$=v1/$@+0L$AF0.$>E/T$?U0E$?[0=$@a05$?K/y$>H/g$>S0}$@-05$A,0=$A20L$?T05$@a0F$@a0)$@V0,$@N/n$?Q/p$
2350|Forest Moss Creeper|20|21|0|gC||0|D560!68~24!OW57%O=6J%N&5{%Lz9b$M,44$Lw9S$Lv99$M`4m$M&9G$MR9M$Mm8v$Mm8l$Mq4t$My4o$Mj9#$MT94$OQ5R$OC5.$OZ4z$OA5^$O>5S$OA5x$O;5l$OU65$O063$Mj5W$NQ5C$NZ5G$OB60$N,4l$Mz5V$N75M$Mp5j$Mh5a$N:5d$ML4w$Nr5@$Nc6*$M;9X$NH6($NB64$
30|Forest Spider|5|6|0|iC||0|30!3_8o%4e9U$4B9.$4D8r$4+9q$3{9Q$3w90$3r8v$3Z9C$3>8i$3I8A$3R8^$3f8S$3k8;$
4415|Giant Darkfang Spider|39|40|0|iC||0|141!;z3^%:,2q$:@3R$:+3I$:.39$:h3$$:b33$:J3T$9}32$:-3%$;v3H$;Q2u$;C2q$;12p$<93r$;q3k$:X3<$<+4#$<.3m$:e3F$;i3L$;`3.$:W3K$
2349|Giant Moss Creeper|24|25|0|gC||0|24!L?8K&Lc91%L28@%Nv4q%NI8g%L67W%M_3/$Lt95$LZ9+$N68b$L(8n$N08v$L08^$MG3b$LA4_$M&7`$Ll7o$M53j$M$4$$M)4<$M-3^$M53^$N941$Ly3o$MG3J$N%3b$M`3@$Mf34$M17a$M$7W$M{3T$LD48$L{8A$Lb88$M;5l$L:4>$LA8:$LW8($Ld5@$LH4o$M*95$L78m$LS4E$Lk4C$Na4S$L}5)$M$4y$ND4Q$Lu4_$LH4K$LX5;$NO4}$N75%$Lj4`$N-4N$LP4x$Lk5Y$MB5d$MK5S$M&5I$~15!O,8X%Nz9D$NI9)$Ok8O$P=8^$OB8M$Nd9D$O98J$Nq8H$NZ8Y$O28`$OF8g$O*88$O08/$Nx8f$OW8@$OF8;$Ox8S$NW9;$
2565|Giant Plains Creeper|35|36|0|dC||0|16!LK1O%J7/{%LO1d%J;/`%LR1A%L^1M$L{2&$Lv1v$Lh1n$L<12$J(0%$IE0y$I}/d$Iy0$$L`1e$Iy/R$Lm1z$L@1T$L019$L_1u$Jm0;$Jd0)$JR0'$L01*$J-0Y$IV1/$Jw0/$JO0L$J[0G$JZ0-$Jl0E$Ju0<$J10D$JI0%$J9/n$J2/e$J*/[$J1/T$
2001|Giant Webwood Spider|10|11|0|gC||0|41!gMB6$g@Bq$g`C%$gIC@$gRB)$gIAx$gVAz$g@B/$g3Bu$gaC2$g=C2$gaAw$
1994|Githyiss the Vile|5|5|0|gC||0|41!gW@[$
5856|Glassweb Spider|43|45|0|||0|28!:g3V%:l3+$<w2s$:c3I$=%2n$=#2e$;U2}$;L32$;i3($;M3_$<935$:n3@$<)3*$<+3;$;[38$:Q3=$;G3G$;T3C$;S3M$
5858|Greater Lava Spider|47|49|0|eC||0|28!:N5S%;m5X%:j4n$<.5`$:n4Y$:Q5d$:d5L$:r5Z$:n5F$:j5f$:S5x$:L5m$:J5}$;D5X$;S5e$;-5H$;?5P$;)5R$;^5`$;V5Y$<%5A$;p5Q$;{5H$<=4{$
16352|Greater Spindleweb|17|18|0|||0|463!GM<'&Gc<&%GW<4%G><5%G^;^%G^;.%GS:z%Gy9d%Ge:^%GW9:%G<9=%Fk9R%GU:m%G^;o$Gc<6$GO<9$GS;c$G`;D$Gb;M$Gj;E$GM;N$GS;1$Gj;5$Gf:u$Gz;7$G{;#$H+:Q$H)9b$Go9d$Gc9r$Gf9a$Go9$$GZ9_$GX8l$Gr8r$Gi8m$GZ8U$Go8L$GZ9h$Fm87$GM9.$Gk95$Fa9C$GV;D$G>;y$
505|Greater Tarantula|19|20|0|cC||0|36!4t0Q&4{0^&530R%5)0V%3Q/c$4s0F$4g0?$5+0t$
569|Green Recluse|21|22|0|g||0|34!2>5G&1>9s%2E6i%/s9^$2E6Q$2655$2@5+$0-9Y$2<5c$2E5r$0J9_$2<5S$2;4s$2E6D$2>6*$2B66$2<6<$2>6L$285w$0Y9e$0m9`$
14472|Gretheer|57|57|4|dC||350|261!1wA>$
12433|Krethis Shadowspinner|15|15|4|d||720|21!S-=p$
7319|Lady Sathrah|12|12|0|dC||0|41!gcAr$gfBj$
1111|Leech Stalker|21|22|0|||0|40!D$1'&D*1f&D@1?%Cx0c%Cd0h%D,0R%D+14%Cy1c%Cn0r$Cm0{$D11=$D$0P$Ce0L$Cq0i$Cm0M$CY0X$Cl0W$D$0h$C{0p$D-0Z$D%1J$D$1<$D.1J$D91U$D<1i$
1112|Leech Widow|24|24|4|||1200|40!D=1^$
22132|Mature Cavern Crawler|65|65|0|||0|475!7m_u$7TbV$
43|Mine Spider|8|9|0|d||0|30!5C6V'5;6g%5F6c%
1781|Mist Creeper|13|14|0|gC||0|21!Rz=t+S*=n(S#>%&S,>#%Ro=r%
1780|Moss Stalker|12|13|0|cC||0|21!Rh=x&R^=p%RU=p%R^=k%Re=q%RT>&$RO=`$RE>&$RN=w$
471|Mother Fang|10|10|4|g||60|30!5?6S$
17523|Myst Leecher|17|18|0|iu||0|476!/X.(&/?.$%/J-z%/c-o%/A..$/;.7$/g.3$/w.?$0..Q$/m.R$/f.O$/[.N$/H.M$/A.>$/3.J$
17522|Myst Spinner|16|17|0|u||0|476!/T-h%/R-v%/p.?%0'.H%0&.V%/L.I%/3.>%/K.%$/=./$/x.G$0%.?$/[.H$/U.Q$/9.R$
574|Naraxis|27|27|4|e||60|34!1#4'$
31747|Necrotic Webspinner|79|80|0|dr||0|492!:5?D$:B?>$8@>:$8R>B$:%?m$9/>P$:(@($
1688|Night Web Matriarch|5|5|0|d||0|20!Ty=p$
1505|Night Web Spider|3|4|0|d||0|20!Tn=f)Tm=T)Tg=p'Tw=r'Tn=y&Tm=_&Ti=b$
1824|Plague Lurker|54|55|0|g||0|22!T52b%T`1<$Tm1h$TL2i$TJ2($TM2z$Sg2;$TE3($SR2j$T^1s$T52=$TM2>$Tv1e$Sd2V$TO1n$Tm1R$T82)$TT2`$TR1@$Th2q$TV2p$TG2^$S[2_$TS1Z$Sv1I$SY2r$SS2{$Su2U$T11D$Tq1G$Ts13$
2563|Plains Creeper|32|33|0|dC||0|16!K5/U%J817%KK.>%K=.b%Jt.d%KK.V%JN0x%Jw3l$J02;$J72D$K53l$Jw3T$Im1j$JC1t$JO2O$KC3G$LX/H$Ka3q$K+4#$M82y$K&3d$JE1^$JL1N$KU4*$K44#$K5//$L)0u$Ip1@$J(16$J&1`$K).}$IO1S$LR1}$K{1;$L.1R$L(1Z$L..b$LJ0=$L'/C$L33e$K:4)$JJ1V$K-3Q$Kq11$L'3I$JE1F$Jy.V$K6.O$K&.s$K=/&$K5.j$KC.a$KE.j$L80O$Ka/;$Jx2N$Jf1J$KY4#$KV3R$L)0`$
539|Pygmy Venom Web Spider|18|19|0|||0|34!2P5V&2c6N%2V7,$2R4x$2N43$2M5@$0'9t$2Y5J$/u9h$/n9_$0?9z$2V6$$2Y7%$2?7W$228)$2%8L$2K50$2A7n$0X9p$079j$0G9r$0d9p$1/:)$1A:)$0G9h$0a9x$0O9y$0l9g$2$8o$1y9d$0s9x$1)9}$189y$
11370|Razzashi Broodwidow|61|61|1|e||0|D309!7
14532|Razzashi Venombrood|60|60|1|||0|D309!31
8277|Rekk'tilac|48|48|4|eC||1740|28!:Y3L$:c4&$:Z5L$<Q52$<L3X$
20998|Ridgespine Horror|68|68|0|u||0|475!=C[6$<cZy$<u[+$
20714|Ridgespine Stalker|66|67|0|u||0|475!:,[G$9{[D$9E[?$9<[?$9-[J$9j^p$:t[q$:o[k$;8[X$;M[P$;N[i$;W[g$
23958|Riven Widow|70|71|0|d||0|491!.;/_&.K/W$.%/J$.2/b$.K/b$/$/r$.2/W$.:/r$.A/u$-v/S$.F/}$-Z/,$-g/2$-g.{$-n/?$-o/J$-w//$-w/B$.%/:$.T/s$.Z/l$.^/{$.`/b$.f/z$.p/s$.s/f$
11739|Rock Stalker|57|58|0|||0|261!02B-%0VAq%04Bg%1/A(%0eAU%0$AK%/l@k%/u@V%0?A$%0k@f%03AJ%0W@d%0MAl$0GAe$0`B#$0FB<$0.BM$0OB=$0MC:$0BAs$0iAv$0>Az$0YB:$0{Ae$0YBO$0PB`$1-B'$0PBH$0OBt$0%BI$16AQ$10A>$/{@h$0zAC$/uAZ$0.@r$0kAm$0BBv$10@E$11An$0#A#$/`AQ$0'A3$/sA:$05B<$/UAc$0>@b$/eAg$0G@g$/s>i$/nA%$0HA2$0*A,$0QA&$0,AW$/fBv$0{@6$0aA?$13A5$05AR$
11738|Sand Skitterer|55|56|0|cC||0|261!49Ak%3^=^%3J>@%4*?I%3P?0%3h?V%2x?,$4EA`$2a>=$4WAD$4*?x$38>/$44Av$4+AY$4BAC$2t>q$4;AO$3Z>h$2u>{$3B=p$2x>'$3*=r$2i>H$2V>Q$2Z?'$3tB3$3pB+$3t?#$3a>r$3M>I$3Z>U$4L?h$4Q>s$4E?*$4J?0$4h?L$4y?U$4i?s$47?M$4M?W$4F?J$4=?S$4U@8$4M@5$4`@+$4'>n$3FAA$39AJ$3OAS$3YAU$3OA`$3AAX$3;A$$2g>d$2c>{$3%>N$2x>W$3:>8$3N?K$4D>z$
5857|Searing Lava Spider|45|47|0|eC||0|28!:X4=%:_3g%:i3j%:53k%:f3{$:Z4*$:`4A$:w3n$:h4/$:93X$<Y3X$;(4E$:w4;$;,40$<f3f$<63n$<)4#$<=3o$<+3s$<:43$<R3d$<W3k$
14266|Shanda the Spinner|19|19|4|dC||153|35!?S,Q$
858|Sorrow Spinner|36|37|0|iC||0|38!1W09%2C/Y%28.r$1m04$2J/2$1$00$2C/H$2G/@$2K/U$2J/n$2F-A$1P/w$1>/g$2)0Q$2)/L$1c0;$1E0*$1/0R$1G0c$1#0P$0v0D$1.0A$1$0<$1E0o$1p0X$
16351|Spindleweb Lurker|14|15|0|||0|463!I%;M%I.;.%Hy;1%HJ;K%I8<7$I$<5$I/<2$H4<?$I7;b$I';P$I,;#$I-:S$I#:Q$I+:D$I::y$Hm;<$He;D$H$;y$Gx;j$H4;6$H0:{$H9;=$Hf;5$Hu:`$
16350|Spindleweb Spider|10|11|0|||0|463!Is:p%Iq:K%IS;P%JB:T$J9:[$J0:T$J2:e$Jv;T$Jo;a$Ju;j$JN;a$J8;`$J0;E$Ie:s$If;($IT;($I[;1$IU;=$IO;7$
10375|Spire Spiderling|55|56|0|||0|D229!11
10359|Sri'skulk|13|13|4|d||1200|20!UR5X$
442|Tarantula|15|16|0|iC||0|36!3F31%3O3>%3K3)%3u2M%3e2e%2o3/$2o3%$323($3=3#$323=$3.37$3{2X$3T2{$3a3.$3V1a$3R2J$3T25$
17236|Tcha'kaz|43|44|0|||0|26!NI1/$
20682|Terokkarantula|65|65|1|e||0|478!(oXT$
32475|Terror Spinner|76|76|2|dr||480|496!:@,b%9s+f$
8762|Timberweb Recluse|47|48|0|cC||0|181!Q(1*%Q'0>%Q#0)%Qf//$R,/,$Qi/B$RL-u$Qs/:$R:.l$RH.q$R8.3$Q<0F$Pz09$Q^/B$Ru.e$Pt12$QV.g$Qu.r$Pu0-$Ra.&$Q*0}$
28221|Trapdoor Crawler|75|76|0|iu||0|496!4o/d$4}0.$890{$5/0J$8+0z$8=0S$5#/p$5/0%$5009$8n0V$8Z0G$890E$8L0F$8o0G$9V0W$9H0X$9%0V$950V$8[0V$8L0X$8y2&$8d1}$7V1w$7k1?$7t1g$7m1w$7_1M$7Z1E$8%1F$821C$8<1L$8:0l$8L1d$7o1V$851f$831T$8B1u$8A1g$8A1U$8%1d$8,1L$
1822|Venom Mist Lurker|50|51|0|||0|22!SW5G$SR5.$T45I$SX4p$S150$S[5n$T&5y$S@4y$SQ5R$SB5>$SS4Y$S15>$SA4i$S@50$Sk5G$S@5P$SH5U$Si5w$SP5a$Su5>$S{5p$T+5@$
15976|Venom Stalker|81|81|1|||0|D533!12
217|Venom Web Spider|19|20|0|||0|34!0$9M%/d9L%2O5W%2G5$$2a6C$/{9B$2@58$/{9U$244b$2F5G$2C5T$2V6Q$2M6($1#9`$109r$2C7L$2P7%$2)87$2&97$1N9p$1E9z$1*9g$2N5s$2U6`$1}8{$2-9D$2M6:$2G4o$2N6p$1'9p$0Z9m$
1555|Vicious Night Web Spider|9|10|0|d||0|20!UJ5s%U@5b%UP5G%U462%U^6*%U@5l%UK63$UT5d$Ub50$Ud5@$U/5c$U(5j$UA5P$U&5t$UA5s$UY58$UG6($U65y$U`5N$UZ5F$UU6#$U75X$Uk5}$Ut6)$Ud5c$Ud5t$Uk5k$UY5k$UZ5Y$U96A$
1998|Webwood Lurker|5|6|0|gC||0|41!cx>}%d>>i%d1A*%dhA;%d/?,$eZB4$dY>i$dwAJ$ce?.$dr@%$eWB%$d+@{$dFAC$cnAJ$cw@{$cvA2$cZA6$ceAB$cbA-$dj@&$dr?v$dr@.$dV@%$dO@.$d%?[$d6?^$dF@6$d-?S$d5@%$de@F$dNAA$d>@.$
2000|Webwood Silkspinner|8|9|0|gC||0|41!eUBO$efBU$g&As$f{Cm$ffB>$enBN$g/D$$ewB5$foA{$g+C'$g$CV$ekAk$e_Ba$g$Cz$enAu$evBW$
1986|Webwood Spider|3|4|0|gC||0|41!gM@N(gV@a(gY@Q&g=@S&gC@I%fy@F%g5@`%g?@c%gf@`%g$@S%fm@[%g#@b%gE@W%gK@k%gL@h%gU@J$gc@h$g_@Y$fp@O$g,@Y$fz@>$
1999|Webwood Venomfang|7|8|0|gC||0|41!b_BA%eHBw%d3C5$c'@#$bsBi$bz@z$cK?F$bPB5$bj@5$c)@q$eOC7$eTCK$b_@x$bkBr$bxBC$bsAl$bkAf$dDC5$bj@z$bs@.$bs?v$cBB:$c*B;$dAC)$c6B,$bvBZ$dsBO$e(B[$
3821|Wildthorn Lurker|28|29|0|dC||0|43!Ni5S%Md3X$N83r$N13f$Mx3R$NU3x$Lm3v$Mf3u$L}5E$N33Y$Ns44$N[49$Nh4*$NL5+$L@4<$LT4?$Ni3j$L@4,$M+3w$LY3z$Nu5*$Mi58$NH58$NU50$LH4($
3819|Wildthorn Stalker|20|21|0|dC||0|43!NJ?+&JE7;%ND?b%MN?P%N3>G%Nm@<%Nb?(%N??F%JR8<%N};w%NB=o%N,?b$Me?,$MZ=h$NG?;$MZ?e$MX?A$Na?v$No@)$NY@&$N$>D$Of=U$N^>v$ML??$NQ?F$N$={$M=<{$N1>T$Mr?l$Mf>j$M_>/$N:>$$NS?g$MM?2$MD?f$Mw>j$Md?a$MS>*$MO?`$OJ<>$NV;b$Mk?d$MO=.$MP?%$N.?m$N0?v$Mm>*$Kh63$O<<E$OP<b$O`=K$OR<U$Ko7V$K&6i$OE=B$K-8g$OM<$$O5=G$O:<1$P?<[$
3820|Wildthorn Venomspitter|24|25|0|gC||0|43!K69J%NJ7p%Mm8<$Kf9`$Kz9X$L*9<$N_6y$M#8Z$NW6b$NA7i$N96j$NR6v$NI6x$NH7V$LQ9D$Kn9D$Kh9J$Lt7s$KF9g$KO9b$L49O$Ms75$Lv8'$L,9E$L$9y$Mg8@$
2686|Witherbark Broodguard|44|45|0|||0|26!N'0J%Mn/}%Mk0G%N'0X$N#0@$N@0*$Mu0J$Mp0@$N;/c$N6/o$N#/z$N004$Mn03$NW0%$N70&$NS/k$NN/u$
1185|Wood Lurker|17|18|0|cC||0|35!@=,c%@4,?%@O,U$@E,S$@M,m$@0,K$@G,d$@>,m$A).#$
1504|Young Night Web Spider|2|3|0|g||0|20!U'=>&U(=4&Tm=>&U+=K&Tr=:&U6=A%Tw=-%U(=+%T{=G%U1=,%Tp=6%U,=#$Tr=J$U#=3$
17683|Zarakh|19|19|0|bu||0|476!/T.K$
#46|Spirit Beast|Ability_Druid_PrimalPrecision|0|1|61198|3
38453|Arcturis|74|74|2|q||660|490!1D0m$
33776|Gondria|77|77|2|q||284|496!8O-%$73.$$8z+r$8{-{$6G+j$5^-E$
32517|Loque'nahak|76|76|2|||8|493!58E{$9TGf$6NHH$:4E*$8&HY$6%CI$5KD'$63IS$
35189|Skoll|80|80|2|q||660|495!;I4N$
#33|Sporebat|Ability_Hunter_Pet_Sporebat|2|0|53598|60
18129|Greater Sporebat|62|63|0|g||0|467!7zfh%7AgX%3Qdq$3ndj$4)da$3ydo$3}e2$4+eY$3)f+$37f_$2ff6$69aV$6Jbd$6McY$70d^$75eD$6aec$6Gem$6Jf+$7Tf3$7cf>$7ifG$7dfP$7bf_$7kfW$7sfN$7lfg$7sfa$7tfq$7zfz$7lfy$7sg)$8(g&$7{g1$8/g@$8#gD$7mg@$7tgI$7bgK$7bg&$7,fi$6rf_$6^fZ$6Zfp$6:fs$6pg:$7,gH$7PgH$7VgR$78gS$7'gO$75gc$7/gZ$6sgJ$6vgW$6fgQ$6Tg>$6RgW$6DgM$5tg:$
21246|Serpentshrine Sporebat|71|71|1|f||0|D548!6
18128|Sporebat|61|62|0|f||0|467!43`Z%4ydh%4x`B$4=`Q$4,`Q$4'`l$4+`u$4^`b$5*a)$4<a:$4=aL$2yaM$2raW$2yap$43a^$4:aq$45ay$3ta}$3Xb<$35b@$3{b<$4>c0$4$cY$3Zcp$3[d4$3}ck$41d'$40d4$4Jcu$3}dF$3Qd>$3Gd3$4Edb$56`r$5$aS$4KcE$4KcT$4WcY$4^ce$4Sd#$5&d/$5?dE$4ndB$5Ge.$
18280|Sporewing|62|62|0|h||0|467!52^c$
17724|Underbat|62|62|1|g||0|D546!23
20387|Young Sporebat|60|61|0|g||0|467!1>[=$2J[s$2O^%$3'^,$2E^@$24^2$24^?$1L^&$12^H$1:^R$1:^r$1A_.$1A_8$1A__$1<_s$2y_R$2k_w$3(_m$3:_p$3R_i$3X_a$3v_g$3}`($3{_a$1`^j$4*_@$44_.$3u^}$3Z^f$1n^A$3n^2$4;^7$4F[q$4`[[$4`^%$4o[^$4f[F$4{[T$57[=$50[S$5?^g$5b^g$5t^h$5{^n$65^o$6C^j$6L_=$6<_L$6L^Q$6M[l$6D[`$6S[N$6#[<$4p^Z$4x^x$5G_F$5b_,$5l_E$6#_F$5q_M$
#12|Tallstrider|Ability_Hunter_Pet_TallStrider|0|0|50285|60
2956|Adult Plainstrider|6|7|0|d||0|9!Bg>s%?%=l%?9>+%?3;D%B`=%$A3;<$B0;I$@3;.$>w>m$?;>b$B5=:$=z>d$Ay=L$>O>c$>9>e$B-=-$An<_$AB<0$AQ=^$B0;h$>b=[$>Y=o$Av;p$@i>G$>u>($@r>L$@^>V$?h>?$@C>X$@+>I$?f>P$@6>U$@V>+$AT;I$A;<a$?@>I$Ah;[$@K>/$@;>)$A_;n$@N>N$AI>W$>l=+$>m=6$A9;a$Ah=:$?6>9$BH>k$B>>?$?;=a$@G:`$?U=f$?2=T$?[=u$@E=R$?w:l$>'>X$@5={$@f=t$?T>7$
2957|Elder Plainstrider|8|9|0|n||0|9!At<6%BE<0%D$<A%DH<T$C9;`$Cm;z$B%<U$D^=^$BM<O$Cn;i$C%;M$BX='$BK;`$CV<6$BU;Q$C,<t$C?<0$DC<'$Cb;l$Cx<($Dt=E$Ds>$$CX;?$Dx<H$C};N$C<<p$C3:g$Bs<R$B`==$Cv<t$D#=C$DD<{$C0<@$Df=H$CI<C$BV</$DG<q$Bp<Z$C9<Y$Dh<@$DP>3$D=>B$E#<v$D)>5$C%<=$DP;w$@Q:{$Ce;B$C9:y$Bz==$Bb;w$BH;{$Bq;Z$CO;2$Bj;D$C-;C$A[<@$DY=f$C0;$$CA;q$~362!Cz>k$C[=T$
3246|Fleeting Plainstrider|12|13|0|n||0|11!G+5#%Dz3(%D53&%E#7G%DH5p%DD6f%FF7}$E185$F;8f$D{8Q$Et4z$Cj7,$G+7}$Gj7P$Fa4-$GX74$E.30$EH3/$E?3&$E%7h$Dk89$Ep80$DB8Y$E<54$G-75$G/7H$Fy7[$GC8.$EY30$E(9&$DK8k$EA92$Cb7V$H26D$G37-$Fu7$$G?7V$Dp7e$F+7{$Dp8Q$ED7i$Cc5b$EH5*$E74q$EG5G$E*4o$G.4G$G&5/$G07W$G&6;$D{8n$Dj7=$E?8/$EC4w$EX57$E.4y$G77>$G$7f$H96O$G,4_$
2322|Foreststrider|14|16|0|c||0|42!Y_=/%Zk=9$Zg=-$Z_=-$Z4=?$ZE=B$Ys=>$UJ>6$UM?%$ZX<F$Z$=Z$Z?=8$Z4=)$Z$=H$ZF=*$ZF<<$Z%=8$Z@=Z$Zx<>$Yk<T$Yr<c$Z#<n$Z7<y$Z_=R$Y}=)$Z7=T$Zz=,$ZV=:$Zq=G$TG?B$Tr?*$Tc>v$UF>N$Ta?5$UG>m$UZ>J$TW>i$Ze<R$Z0<n$ZI<z$ZT<w$Yp=0$UR>4$Zx<S$U5?<$U&?8$UJ?0$
2321|Foreststrider Fledgling|11|13|0|c||0|42![<=q%V(>R%SB?q%Zj=t$Y+=I$W:>,$Y(=S$U^?+$V'?&$UH>4$Xt=T$XZ=U$VG?8$ZX>($[#>'$Xa>'$UI>@$[C=8$X_><$Y9>r$WF=o$WY=i$Uq>w$Xq=q$U^>,$Y5=M$Y[>l$Uo>2$Uf>>$V9?:$Y/>:$Yo>n$Y)>o$Y^>z$Y'>_$YG?'$Ys>Y$[+=m$VI>}$Z#>T$Xt>%$Z4=t$Yn>L$Z'>($Xt>D$Vj>{$Y:>G$Ur?.$UN>N$V_?)$Y+=t$Xm>2$W)>x$Ul>W$Vz?2$Zv>.$YH>l$Y'>+$Xn>c$Yq?&$
2323|Giant Foreststrider|17|19|0|c||0|42!Rn?V%Rn>'%S)?^%S->M%Ri>k%^c:o%T-?9$S}><$S:?r$Ss?9$RN?T$SH?x$S9?K$S/??$RU?Q$S%?A$RK?K$S$?-$T:?a$S*>l$T8>>$T3?H$S*?4$R@?I$T5?+$Rf?3$Rp=k$R@?8$Rj>s$T%?#$R`?M$Rp?;$RV>m$RV>{$Sm?K$T)?K$T.>k$RJ>{$Sz?_$R_?B$S{?n$RH?-$Rq?)$^A:y$^H:r$_&:b$T5>M$S{>e$^u;%$Sp>a$S:>Y$_*:r$^R;E$^H;M$^Z;;$
24740|Goodie|6|7|0|d|A|0|43!N'?f$
3244|Greater Plainstrider|11|12|0|c||0|11!ER5w%F<7G%Fe7?%Gp6c%E86$%E66x%Dr6*%FI77$Fn6,$Ff65$HD6p$G56I$HA7Y$HK7L$G?6Q$FT7D$EO6,$G(6G$H27W$HK7f$Dw5e$F;5K$GB6k$Fp6^$Dg62$Fx6V$H,6h$FN5B$F`7G$F`5s$Fv67$F`6_$GY6`$Gb6f$GC6[$GP6T$GP6g$H16o$H87o$Fk6P$FW5b$F_6S$F36;$HJ7,$HA79$H=7b$FM7A$HF7m$FW7M$Fq5r$HI6w$Ds63$FT63$Da6x$Fv6C$Ea69$F37b$F37N$E960$E}63$
17374|Greater Timberstrider|7|9|0|c||0|464!+7*>&*+*2&+D)5%*%)V%)g*o%+N)K$)F*r$)>*1$)k)q$*Z*T$*+){$+E)G$*&)>$*u*l$*3*m$+$*($*7*L$+;)N$+D)d$)z*5$*'*E$)q*L$)m*D$)>++$
22807|Lost Torranche|70|70|0|j||0|478!()Z&$'wZ*$'qY`$(#Z<$'{Yt$(+Yg$'qYk$'eYo$'^Yi$'fZ.$
3068|Mazzranache|9|9|4|k||331|9!AW<K$
3245|Ornery Plainstrider|16|17|0|d||0|11!HN8M%A@5N%An5B%Ac6$%H$9?$H19?$HU7z$H=8<$Dy3z$DW4%$HT3i$F+:G$F=::$A[3X$Ad3r$Aw69$Gl8B$H:8{$H/8E$E43n$Iq4y$Ik4I$J)5?$IU4_$I63x$IK43$E[:d$Eg:O$FB9y$E{:P$A75i$HT7Y$H'8D$He7}$DM3u$Dh3p$IW4=$H}3u$AT7#$AY5;$B$5J$Gj8g$H-8[$H:8W$H18d$AZ4D$BZ7e$B#7.$HK8Y$AL4L$AM7.$Bi8:$AQ7G$Au3k$@p4=$BL7s$B#7>$Al7A$B&6u$B(6<$
2955|Plainstrider|1|2|0|c||0|9!>7=_$>@=T$>&=M$=p=_$=g=T$=p=L$=x=D$>H=L$>P=D$>H=+$>P=3$>V=+$>P=#$>H<t$>?<}$>7<t$>?<l$>D<d$>?<Y$>.<}$>&=+$=w=3$=o=+$=_=+$=g=3$=g<}$=p<t$=g<l$=_<t$=x<l$>&<t$>&<c$>.<l$>7<c$>?<I$>G<Q$>P<I$>G<@$>7<Q$>P<8$>?<8$>/<8$>7<@$>/<I$>&<@$=w<8$=g<'$=o</$=g<8$=_<0$=_;y$=U<'$=L;y$=U<8$=_=;$=T=D$=L=<$=L=+$=T=3$=U=#$
2172|Strider Clutchmother|20|20|4|o||120|42!SB?q$
17373|Timberstrider|6|8|0|c||0|464!(5+=$'q+I$'X+;$'`+a$'V+J$&W+_$)/(Q$)h(e$)r(K$*4(s$)y(S$(f)p$(_*&$)?)s$)G)+$)8)($(l)?$(s)1$(t(h$(j*7$({)y$)7)u$)()Z$)4)d$)+)E$)4)3$(p(_$'Q+.$'W+`$&e,6$)L(p$*/(^$
17372|Timberstrider Fledgling|5|6|0|c||0|464!'q*G%(=(e%'{*N$'c*T$'U*J$&`*3$'%(_$'/(_$''(,$(J'X$)+'L$(N(>$(E(U$(<(Z$(M(Y$(6(F$'l)q$'x*$$'Z*0$'I*J$'7*e$&l*2$&O)p$'*)u$'i(8$(3(.$(B(%$
#21|Turtle|Ability_Hunter_Pet_Turtle|1|0|26064|58
4824|Aku'mai Fisher|22|23|1|||0|D48!6
4825|Aku'mai Snapjaw|23|23|1|e||0|D48!7
6352|Coralshell Lurker|53|54|0|a||0|181!RD'H$NZ*;$S%(9$R4*H$LS,t$LR,1$LR+W$Nj*/$NN*@$NG*n$M`+X$RF*n$S1(@$Ld-q$N6)>$R3*Y$MN)-$N7)K$Nc+m$O%,k$S3'{$LQ+x$NQ)p$O+,d$Ne,V$SP'}$NZ,Q$MQ+M$MF)<$O',V$Rg(2$Rq(9$Ri(Q$LL-#$Nd+:$LC+5$RE(1$S''q$QH-,$Ri(@$Lm.1$QV-1$R_'s$Mg)=$M:)L$
6369|Coralshell Tortoise|50|52|0|a||0|181!T;(($TL(K$Tw*l$TE(D$Ta(Z$T,()$T^(K$To(n$
14223|Cranky Benj|32|32|4|e||2400|15!R87U$
7977|Gammerita|48|48|0|f||0|26!Ny+&$
4887|Ghamoo-ra|23|23|1|e||0|D48!1
8213|Ironback|51|51|4|d||1200|26!OY*v$
3653|Kresh|20|20|1|f||0|D43!1
4397|Mudrock Spikeshell|35|36|0|d||0|141!@51m%?H3$%?{2,%?;2?%=#1k%?21u$?n2p$?o1Z$@,2V$@%1V$=x1C$=b1F$=f1[$>f1Z$?r28$=g1l$=s1u$?y2^$@(2F$?{1}$=w2#$>r1Y$?12t$?<2}$?m2h$?X3.$?*1j$?e1x$?[2,$?n1y$?K3-$>e1f$>M2'$>`1x$?+26$>s28$<k1U$<S1Q$<`1T$=31m$=f2$$
3461|Oasis Snapjaw|15|16|0|f||0|11!CG7Z&CI7{%CK80%CI7r%CS80%CQ88%Bj5H%Bx5I%Bq5Q%C[82$C?8($C[8($Br5>$C=7W$CK8&$C&5@$CG7j$Ce8/$C.5I$CQ7{$CQ7e$CA86$By5=$B}5X$C'5P$Bd5H$Bi5A$
2505|Saltwater Snapjaw|44|45|0|e||0|26!OA*g%O3*u%N(+;%OA*r%Ot*S$P0*O$My+($N}*Q$N0+$$MU+%$Nb*I$Lt+D$Mg+%$O4*Q$NN*[$P3*j$PI*m$P=*b$Nb+$$OQ*g$PB*t$Na*X$NM*I$Ow*f$NG+-$Oo*k$O^*m$Oe*g$P/*s$P(*p$OR*w$O2*c$Ow*w$Ns*k$M*+O$P.*d$N#+S$Mo++$OK*n$N6+J$NJ+P$N5+<$Nr+2$Ni+<$Nk+-$N}*a$N?+C$Ns*Z$Nb+3$Nk*v$Nb+D$NQ+D$N{++$NJ+8$N,+W$N%+_$N.+D$N6+`$NX+=$
25482|Sand Turtle|70|70|0|a||0|486!.FKQ$.sKT$/9Ki$/4KY$.}Kh$
13896|Scalebeard|52|52|2|f||720|181!Q/-,$
2408|Snapjaw|30|31|0|||0|15!PY9.&Q:86&P_9#&Oa4f%Rq84%R07`%Qv7k%R77Y%Pq8o%Q(8R%PF9P%Qc8#%QH8(%PI3y%P740%Ot4K%Ps8_%RW8$$PN9F$Pm8y$R_7r$Pq3>$Q08J$RV7a$PG9b$Qw7d$Qq7r$Q18>$PR96$PO9?$PD9H$Qf7u$QK82$QX8+$QP8'$Q@82$Pl3I$P@4+$PV3j$Pc3Y$P045$PO9.$P{8Y$Q&8G$Oj4a$Oo4U$O{4;$~D560!29~24!NH50$N&53$N753$O#50$O05.$OA5($NY5-$Nj51$Mp5@$Ld69$M,66$Lt69$MV5e$MJ5y$M>62$Mh5Q$
4144|Sparkleshell Borer|32|33|0|a||0|61!4,2i$412N$3l2S$4527$4H20$3o3c$
4143|Sparkleshell Snapper|34|35|0|a||0|61!6`2O&572{$632<$5r21$4^1e$6h2t$6f2F$5b25$5d2i$612$$6j2T$6R2V$601o$5Z2:$5G2E$6C2=$6x2r$6F2$$5S3/$5A3-$4o3x$5@1m$5'1p$4g3{$4`3g$5/1m$5&2=$
4142|Sparkleshell Tortoise|30|31|0|a||0|61!6d2H%6p2W$6m3D$6g3($6d32$6`2U$6g2>$6T2<$6^2M$6C37$5}3A$6D3`$6S3H$5t3t$6W3Z$5}3J$5i4,$5Q3`$623H$5^4+$6^3u$
14123|Steeljaw Snapper|42|43|0|f||0|161!2506%3J05%2F0,%15/x%2v0L$0=/1$1I/w$0a/T$0[/{$05/#$0s0%$0=/($0K/N$1*0/$3B08$1S/w$0{/y$3303$2c0$$3$0*$1A0$$1t/x$26/{$0y0,$2{0#$3:0*$2S0Z$0Y/B$0d/u$0p05$2U00$2+0$$0b03$3T0+$3-0E$3:0#$1z0+$0J/<$0i0($
13599|Stolid Snapjaw|45|46|0|f||0|D349!26
5431|Surf Glider|48|50|0|f||0|161!)`3?&-Z0N%.B/C%)?2_%)A31%*d1T%)(2`%)e1}%)o3k%)Y2s%*61T%)c27%)V2E%+-1J%*Q1I%)[3.%-D0Y$-d05$-q0`$.a/F$-g0i$..0D$.`/9$-x0J$-C0e$-x0T$.7/u$-K0d$.B/l$.:/[$.G/a$.L/;$.A0#$.&00$-w06$.S/M$-g0>$-U0f$..02$.Z/P$.*0P$.R/`$-f0I$.+0$$.U/1$.-/p$-90`$.m/D$-V0D$-d0X$.>08$*.1h$*F3}$)q3W$)}3R$*G3l$*%20$*I1e$)O2^$*83m$
#32|Warp Stalker|Ability_Hunter_Pet_WarpStalker|1|0|35346|34
23219|Blackwind Warp Chaser|69|70|0|a||0|478!(TWU%'oUA$'tUj$'yU6$(#V:$(+V,$(2V:$(BVg$(KVq$(LV`$(RVh$(RW@$(TWa$(UW.$([W&$(fW1$(gWN$(gWb$(kWV$(nWG$(uWP$)&WH$)*U/$)5U$$)kWZ$*;V_$*iVi$*jV`$*mW.$)pV^$(%UW$(:V.$(IW#$(<Vo$(YW6$(@VR$)gVU$)oW?$(QVz$
18884|Warp Chaser|67|68|0|o||0|479!=4Sa%=:RG%=%Qw%=SSr%<AT+$<ESr$<KT#$<:Ra$<4Rg$<0RT$<XRB$<?R'$<QQ[$<mQg$<jR+$<sQm$<eR4$<tR4$<iR?$<xRN$=&Re$<RSn$<cSa$<WT#$<tSR$=0Sp$=4SJ$=;SS$=>Se$=2S<$=ESZ$=ISP$=DS9$=HRt$=ERP$=8RY$=ER_$=6RP$=MRK$=KR4$=:R6$=DR=$=5Qp$=2Qe$=-Q^$=&Qj$<{QQ$<jQV$<tQZ$<dQ^$<uQK$=1QR$=CQf$=;QY$=GQw$=LQn$==Rk$=NSA$=ZSC$=TSG$
18465|Warp Hunter|64|65|0|a||0|478!)e_d&)q`3%)g`;%)/_r%)&`%%)7_i%*)__%)x_O%)q_o%,,YR$,'YG$,.Yp$,:Z6$+>_$$+6_?$+A_A$+J_=$+2_F$+I_Q$+K_[$+4_q$+,_g$*D`0$*J`:$*;`B$*<`:$*)`>$)}`>$)j`-$)p`M$)q`&$)U_y$)N`'$)Y`.$)@_v$)J_q$)<__$)E_L$)9_T$)M_[$)@_=$)<_-$)@_$$)C_5$)a^f$)l^m$*6_&$*._9$*(_?$*1_G$*J_,$*R_7$*S_?$*X_%$*;_N$*H_J$*9_`$*5_j$*&_q$)f_y$
18464|Warp Stalker|63|64|0|a||0|478!-&V?%-SXJ%-WWE%-A[c%,=V)$,OV,$-lV0$-[V<$-)VS$,sVR$,hVY$,UWY$,eWc$-(WR$,PWG$,-Wl$,qX)$,qX3$-3X?$-2Ws$-2X&$-DXC$-GXK$-NX4$-gX<$-NWy$-KWk$-wWa$.'Wa$-yW;$-fW#$-eW1$-JVm$-OVa$-YVT$-pV=$.(W,$.#W2$.GWE$.QW;$,O[x$,p[C$,z[E$-#[a$,w[l$->^7$-+[V$
#44|Wasp|Ability_Hunter_Pet_Wasp|0|0|56631|60
18283|Blacksting|62|62|0|b||0|467!3nbU$
20197|Bogflare Needler|62|62|0|f||0|467!5/a3$5-a#$6*a>$61aE$6Ab($6QbV$6JbN$6Jbs$6[c+$63c)$64c7$61cL$6=c`$6;cn$61cg$6,co$6>d&$6*d*$63d*$5zd.$5ld/$
20198|Fenglow Stinger|62|63|0|g||0|467!5>gm$57gt$54gd$5,gz$5:gS$4Gfz$41fo$4hh3$4ph9$4Kh,$43h1$44h#$
22182|Lightning Wasp|70|71|0|j||0|475!>O_`$>i_I$>o_Q$>S_k$>__i$>L_o$>S_x$>p_n$>L`+$>H`2$>A`8$>G`@$>}_Y$?*_S$?._u$?0`($?#`%$>i`2$>w`4$>a`A$>W`E$
19632|Lykul Stinger|64|64|1|cfjp||0|D546!2
17732|Lykul Wasp|63|63|1|cgjp||0|D546!6
18133|Marshlight Bleeder|62|63|0|j||0|467!2jfF$2qf:$2pf+$7/d@$7.e*$70e^$6xel$6med$6Ve[$6Iec$6He}$6Qf%$6Qf4$6ff0$7'fa$6VfT$6UfF$6Mf`$6Sff$64fy$6Ef{$69g&$6gg>$6Yg6$6Ag@$5}g?$5qgJ$5jgD$5bgI$5/g6$57gD$5AgI$5(fw$4^fg$4NfW$4DfL$4Gf)$4Jf3$4Sf,$4Me}$32g>$
28085|Sapphire Hive Drone|75|77|0|||0|493!5bDd)5;E3)5XD[(5JDZ(5<DV'5lE?&5-FZ&5/Ej&5KFW&4jDu&4}E`&4zDz&4tEk&5/Ew&4{EP&5-D{&57Dj&5ZDt&4hEU&4kE}&5/Dd%5TDl$
28086|Sapphire Hive Wasp|76|77|0|||0|493!4mEv&5FDa&5*E)%4sD}%4{F.%5`Db%5cD{%4jE1%5+Ea%5/DI%5.Ez%5HE(%5MDt%4_F7%50F-$5?F+$54EV$5ZEg$4mEi$4zDR$4tEP$57DV$4mF;$4cEe$5mD2$5AF>$5JF^$52Fc$5-FO$59Fq$5/Dj$5,DR$5'Da$4cDs$5QFx$5bEO$5#ER$5$El$4zEb$5'Es$5@E@$4xEH$5%Dt$4lDt$50Ds$4dDf$5>FO$5GDo$4wDl$5VD_$4kEW$4aES$4gF#$
18132|Umbraglow Stinger|60|61|0|g||0|467!3b_v%3v`.%3f_S%1p^O%1R^:%1(^B$2>[q$2_[r$2f^*$2U^/$2t^8$3*^K$2q^Q$2V^@$2>^:$1x[z$1*^Q$1A_L$1[_e$2#_f$2<_^$3%_K$30_i$31_V$3K_p$3e_f$3n`)$3}_=$44_>$3y_,$3n^e$2<^I$1i^Z$1S^Y$1}^A$6;_,$6[[g$6J[V$65[?$5s[0$5O_/$5s_;$5{_i$5:_t$3/`0$2a`'$2M`9$2:_}$2f`S$2a`l$2r`z$
#27|Wind Serpent|Ability_Hunter_Pet_WindSerpent|2|0|25012|14
5349|Arash-ethis|49|49|4|a||165|121!<ODX$
5834|Azzere the Skyblade|25|25|4|e||300|11!>s8M$
4117|Cloud Serpent|25|26|0|a||0|61!6_8+$7g8.$8x8C$6E7^$7(7b$
19428|Cobalt Serpent|68|68|1|||0|D556!4
3630|Deviate Coiler|15|16|0|||0|11!Dg88$DL7{$DT8;$D@81$
20797|Deviate Coiler Hatchling|11|11|0|i||0|11!DJ8$$
5056|Deviate Dreadfang|19|19|1|b||0|D43!11
3631|Deviate Stinglash|16|17|0|g||0|11!Do7k%Dw7I$De76$DM7M$DU7M$DO7U$
5756|Deviate Venomwing|19|19|1|g||0|D43!12
4119|Elder Cloud Serpent|27|29|0|a||0|61!7,5d&7,5o%785{%7D5>$7V6>$6v5m$7;5s$6{5g$6x5C$7*5X$8X:s$7{:@$8O:H$83:U$7H5l$7@5e$
21123|Felsworn Scalewing|66|67|0|||0|475!<Y[9$=#[8$=_Zu$=oZT$=WZZ$=NZf$=5Zm$<*[.$
3249|Greater Thunderhawk|23|24|0|||0|11!<$8o%<K7>$<v8P$<@8m$<K7J$<R8Y$<y7t$<a8r$<+8T$<Y8T$<m7r$<^7h$<L7x$;P8B$;t7}$
26806|Guardian Serpent|72|72|0|a||0|490!4Q*h%
5291|Hakkari Frostwing|48|49|1|a||0|D109!7
14234|Hayoc|39|39|4|a||60|141!:N3K$
26446|Ice Serpent|72|73|0|||0|490!0l3.$0Z3H$0e3K$0X3`$1.3M$0l3c$0c3l$0r3j$0}3B$0l3;$153B$0p3S$
4346|Noxious Flayer|35|36|0|g||0|141!=830%?&3A$?K3D$=z27$?J3S$?A3D$=T3b$<{2`$>V2:$=V2B$<v2m$>p2w$>14)$<f1e$=625$>%46$<t2Y$>45-$>E5S$>/5V$>75O$
4347|Noxious Reaver|37|38|0|g||0|141!<K4w$<J4k$=54d$<_5P$<e57$<i5)$<G50$>#4L$=d4_$<F4H$<V6'$<85e$<R4K$
4348|Noxious Shredder|38|39|0|g||0|141!;_5H$;O5K$:m5u$:}4x$:}6;$<*4y$;p5+$<$57$<&5'$;v4f$;u4[$;t5W$;`5l$:W3m$;,5j$;45P$;B5d$;U5c$:J3o$:d3x$:g4,$:V46$:U4e$;s5{$;N4a$;F4W$;W5.$;F50$;,57$;`5($
5308|Rogue Vale Screecher|44|46|0|e||0|121!:vDx$;$E0$;#Dh$;&DW$9XBK$9[By$8KC}$7}D#$9>C.$97Ca$9KB6$9)Al$98AJ$:XD;$:nDC$:ID:$9QD:$9>DF$9GD5$95DA$
20749|Scalewing Serpent|66|67|0|||0|475!9O[?%8{[E%;#^E$;4^($;D[o$;<[c$:u[V$:_[`$:=[Y$:7[E$9t[O$9e[O$9j[G$9`[=$9F[F$9/[?$97[G$8}[7$
28477|Scion of Quetz'lun|76|77|1|||0|496!70,'$7/+n$79,B$7?+y$7=,L$7A,m$7A,}$7A,3$7O,s$7O-2$7O,J$7_,{$7_,m$7`,2$7b+x$7?,X$7h,B$7q+h$7q,$$7o,T$7,,[$
29693|Serpent Defender|72|73|0|a||0|490!3v.{%3o.^$4..<$44/#$4..,$4:.B$4?.Q$4(/%$3n.q$48.[$4%.j$4).I$4+.[$4#.b$
11357|Son of Hakkar|60|60|1|e||0|D309!19
11359|Soulflayer|61|61|1|b||0|D309!9
5708|Spawn of Hakkar|49|49|2|e||1440|D109!2
20673|Swiftwing Shredder|68|69|0|||0|479!<QSn$=7SB$=HSV$=ERh$<oQK$
3424|Thunderhawk Cloudscraper|20|22|0|||0|11!?M7&$>88@$?/7E$?<8#$?U7V$>}8T$
3247|Thunderhawk Hatchling|18|20|0|||0|11!A?7{$B:9-$@67L$A@7f$B&8^$B089$BD8h$A_7}$Ae8;$@R76$@r6m$@s8f$@z8A$@e7,$
5307|Vale Screecher|41|43|0|e||0|121!7zB)$8VB3$83Ay$7^A^$
4118|Venomous Cloud Serpent|26|28|0|g||0|61!6h8)%7e99$6Z81$9-9K$8t9+$6c8F$6n8Y$8):+$9:9v$6S6C$6^63$
3472|Washte Pawne|25|25|0|e||0|11!;T9$$
#1|Wolf|Ability_Hunter_Pet_Wolf|0|0|64495|1
2753|Barnabus|38|38|4|cs||1680|17!:k//$;,/^$;-.K$
30320|Battlescarred Frostworg|79|80|1|aD||0|495P!<<1H$<&1F$
24516|Bjomolf|72|72|0|cD||0|491!-n00$
628|Black Ravager|24|25|0|bs||0|34!0M6+%1Y5>$1z5X$2$5j$056Z$2-5g$1l5P$1e5I$
1258|Black Ravager Mastiff|25|26|0|bs||0|34!1M5A$1[5P$1g5Y$1n5^$2$5m$0@6i$
7055|Blackrock Worg|54|55|0|bs||0|29!7q3O%8(2u$8&4@$8,3>$7o3o$
3861|Bleak Worg|18|21|1|a||0|D33!8
19423|Bleeding Hollow Worg|60|60|0|bs||0|465!0bRF%0`R_%0uR?$0{RG$
9696|Bloodaxe Worg|56|57|0|bs||0|D229!6
10221|Bloodaxe Worg Pup|52|53|0|bs||0|D229!16
20330|Bloodmaul Battle Worg|66|67|0|b||0|475!<a_W$<i_X$<l_@$=>_L$=D_@$=;^w$=g_7$>#_0$>1_.$>._#$>:_7$
20058|Bloodmaul Dire Wolf|65|65|0|c||0|475!88aL%8D`j%8(aD$81a0$8``k$8o`_$8z`V$8da/$8ta6$94a2$9;`z$9``s$
1923|Bloodsnout Worg|16|17|0|bs||0|21!M9<;%Mb;y%M)<3%MA<=%MK<Z$MB<j$MU;z$Ms<1$MJ;x$MW<2$M:;p$MA<J$M[<R$MY<B$MS;s$Mb</$Mi<3$ME;S$
26672|Bloodthirsty Tundra Wolf|79|79|1|adD||0|D575!6
24475|Bloodthirsty Worg|68|69|0|bD||0|491!*)+$$){*s$
30164|Cavedweller Worg|79|80|0|adD||0|495!=g4.%>%4@%=f4<%>)4(%={4&%=r4%%=y41%=h3y%=.4*$=94'$=13q$=V4;$
834|Coyote|10|11|0|c||0|39!2R=6%2@;D%2V<1$3P:x$3Y;$$2p;>$3><2$3B;)$1c:k$2>:{$1n:t$2V:h$1Q:^$2L;%$2F:f$2o;&$1[;G$2$<g$1k;V$2F;n$2N;K$2:<<$2N<m$2E<u$2x<x$2g=*$3)<f$2V<j$2G==$1e=m$2o;V$2F<T$25<d$1v:^$3?:w$3.;6$37;,$1R=C$2T;<$1A;p$1;;i$2y:e$
833|Coyote Packleader|11|12|0|c||0|39!2{<:$3B<1$2i:e$1S:a$2T<e$2U<v$3/<j$2B=>$1k=o$2?=W$1u=8$2,==$1f=F$28=U$1`=[$1v=p$23:c$2#;d$1v:t$1O=D$2`=2$
2727|Crag Coyote|35|36|0|c||0|17!<B.s'<..s%;y.{$<a.{$;u.j$<K.`$<-.=$<%/+$<'.X$<P.}$<I/%$<7/,$<P.k$<Y/+$<^.p$;y.P$=Y._$=/.b$<&.P$=/.Q$=@.c$=M.X$=:.X$;p.[$
18033|Dark Worg|64|65|0|bs||0|477!+Ua((,$a?(+Oa+$+Ua/$
14339|Death Howl|49|49|4|fs||1440|182!RD:M$R,:V$QL9:$
10077|Deathmaw|53|53|4|bs||420|29!8:0<$9D0`$981:$7v0h$
21340|Detrafila|60|60|0|b|H|0|473!+KT4$
69|Diseased Timber Wolf|2|2|0|||0|30!5X7W'6+8/&628*&5y7M&5g7T&6#7k%6286%5H7g%5n80$5O7m$5s8)$6%7v$637v$6:7s$6.7^$627L$5m7Y$5m7M$587j$5E7o$5M7W$5Q7c$
1817|Diseased Wolf|53|54|0|||0|22!Rq3)$U?4#$T;38$T,43$Tg3Z$Tp3t$U&3b$Ti31$U{4#$T$4<$U%3u$Tq4)$UY3s$Ti4%$Sg3K$UH3c$T`3u$V=3d$T44=$U@43$UQ3H$VD3Y$T_3d$V33k$Ti3A$VD3I$VM3R$Uj3A$U?3k$TU4$$T^4^$SZ30$
299|Diseased Young Wolf|1|1|0|||0|30!5o8-(5X82'5y7p'5{8''5K7x&5r8#&5z8/&4b89%5Q8.%5b8,%5O7k%6&8,%4o8J$4n84$5X8)$5f7R$5T7_$
27408|Duskhowl Prowler|72|73|0|dD||0|490!3[*a&3[*k&21+)%4)+[%39*S%3a*T%3@+<%3e*Y%3:++%1`)6$1_)+$25,N$28+z$29,($2P,0$2Q+5$1},^$2e,J$22+I$2'+F$3%,'$3r+g$4B*N$4J*I$4;+5$2A*r$2V+,$3:+s$3J,#$3E+i$34,'$3u+t$3A,0$3?,?$2v,K$2}+B$43+>$1{+i$2B*-$2#,'$3_+T$2a+?$3<+B$3L+@$4+*s$3m*m$3N+R$2^+p$49*K$3k*}$3l+4$3{+.$2X+f$3/+,$3t+=$3-*v$3(*7$4++0$4$+&$3L*w$
2729|Elder Crag Coyote|39|40|0|c||0|17!;N0,%;./Z%;'/e%;<0=%;@1Y%:y0%%;51N%;Z0v%:x/L$;V/h$;H/q$:n00$;@/g$;1/d$:o/r$;h1)$;F/y$;f0&$;,0?$;L05$:u0F$;01`$;;/w$;l0R$;=1J$;515$;K0K$;T0k$<(0G$;S0a$;+1F$;_0X$;C07$:l08$:z06$;30-$;D0L$;r0g$
9690|Ember Worg|51|52|0|cs||0|29!890-%8o0$$7{0A$9C0y$7b0T$7i/u$
24026|Fanggore Worg|70|71|0|bD||0|491!/I/Z'/R/m%/</i%,'/)$-M-o$,7-g$.k03$,Q.}$,P.6$-^.b$,Q/C$,I.s$,c-_$-3.?$,H/:$-3..$,X.s$-T-w$-g..$-^.&$/M0'$.60>$,c.X$,H-g$,@.&$,P-o$,P.&$,^-y$,t-o$,k-g$-*-^$/`/T$-*-n$,8-T$.a0P$,@.{$,G.O$,H.b$.R0K$,7-w$-M.b$-g.Y$,Y..$-L/S$,8/K$,@/S$,H/Z$,k0%$,7.-$-_.6$-o0-$,Y.b$-+.7$,k.P$,k.b$,A/2$.E0B$/*0'$/>0($,H/J$
8961|Felpaw Ravager|51|52|0|||0|182!XL9H$X_9G$YD9E$Y>9q$Xg9=$XT8)$Xx9/$Xc8Q$XT8O$Wh9q$Wj:'$Ws9g$Wo9V$Yr9M$
8960|Felpaw Scavenger|49|50|0|||0|182!S+;6&S6;F&W>:8%WQ:1%WG:-%W.;v%W0<$%W-:S$Vv:V$X1;=$W7:J$W7:X$Y,:J$WA:;$W>:B$Xh;7$U^<F$TN;e$UZ<8$VK<F$VN<Y$W'<)$VR<O$W';q$Ui<?$VS<8$X%<($X0;^$XC;U$X@;G$Y&:q$U9<H$U&<J$Tp<J$U9<9$SB;6$S@;E$S3;;$S(;=$
8959|Felpaw Wolf|47|48|0|||0|182!Qq;k&Qc9t%QS9j%QF:<%Ql:'%Pj9K$Q(9^$Pr9F$R#:9$R$;D$Qb9z$RM;j$R%;V$Qw;`$R$;x$Rh<T$R_<O$Q+:)$Qy;o$Qw;>$R7;*$R':R$QY9q$QI9_$QS9w$Qo:c$R#;h$RE:v$R-:l$R$:u$Qt:[$Qt:n$Qd:[$Qp:S$R':I$Qg:0$Q;:)$Pl9k$Ps9r$Q8:I$QD:0$Qf:J$
19459|Feng|60|60|0|bs||0|465!1(RI$
2728|Feral Crag Coyote|37|38|0|c||0|17!;/.M&;T.O&;J.b%;w.,%;v.8%;K.0%;[._%;[.>%:v./$:z.6$;s-x$;+.?$;?.-$;,.4$:o/1$<&.,$;M.>$;=.>$;f.9$;h.M$;a.-$;5.'$;I.F$;p.Z$;=.P$:j.U$:c.z$:u/:$;p.P$
29358|Frostworg|79|80|0|aD||0|495!;l1'$;z1F$<*1-$<F0s$;r10$;q0n$<+1f$<81J$;s2/$<<1p$<'1}$
3825|Ghostpaw Alpha|27|28|0|a||0|43!L78.%Mk6k%L87^$NF8;$O)8n$No8M$L/7u$Lk7V$LF7M$Li7=$L^7X$La7C$L@8($MK7&$O892$Ni8t$P(9I$Mf6)$L37f$MR6D$Md7%$Ma6X$Me6?$
3824|Ghostpaw Howler|23|24|0|a||0|43!L,:&%L;9B%L(9P%K=9I%K{8v%LA91%LG95%L49q%Kw9s$L/9`$Kg9C$KV9D$K59F$Kb9Q$KQ9S$LQ94$Kx9U$L^9D$Kv9>$KE9j$L$9#$K_9Z$KV9l$Kf9*$L&9t$L/8Z$
3823|Ghostpaw Runner|19|20|0|a||0|43!JI8F%NW?'%N0=k%JF7l%NY?l$Mj=s$Mo>>$MZ?c$Mr?_$N$>F$N4?t$N(>[$M3=>$Ne?v$Ma?%$M4?8$Nn@)$Ms>i$Mu>_$N&>O$MH?_$MW=t$M$?-$QM?Y$Nc?7$Pw>G$NI?Q$Nk@9$Mh>3$R<={$QD>T$Qh>D$R(>V$NH>l$R3>M$Os?s$Om@-$NB=a$Pa>{$PN?7$K$8o$N9=e$P.?f$N:=Q$MH='$N=?u$NS=r$PW?$$QN>X$QK@-$LN6C$QZ=w$P3?)$PR?S$Pj>6$Pk?`$Op>v$K?8S$PB>@$M;=D$
9697|Giant Ember Worg|55|56|0|cs||0|29!7p5A$7V5A$765P$7h5V$
12431|Gorefang|13|13|4|ds||720|21!S1;#$
27578|Goremaw|75|75|1|bD||0|490!4=(L$
1922|Gray Forest Wolf|7|8|0|||0|30!4<6b)406i'4G5d%4A5q%4E6#%405x%4-6Y%4969%466o%3z6h%3x5D$4.5F$4&5N$455B$4-5Y$4?5W$4?5N$4=5F$4L5Z$4=5e$4K5j$4c5q$4`5y$4U5v$4:6$$3u5j$4%6/$4160$3m6R$3x6J$4=6J$4P6=$4^6.$4K6U$4T6d$4I6`$4F6u$4;6s$3j6c$
26592|Graymist Hunter|73|74|0|dD||0|490!2V1K'0;1['1L1R&0b2q%1j38%2M1S%2?1a%1t1l%041b%2{/($283H$1-2q$0S2^$1[3I$2#3&$2u.}$1A3E$2%3E$2-1p$2N2D$2T28$2V2N$1*2i$1Q3;$2O,j$1d3+$/^2H$/P2E$1S3-$1z31$1`2{$2_,i$1D1b$0s2.$1<1b$2.1f$1y1w$2%1l$1k1y$1{2'$3*1F$0;1h$
18670|Ironjaw|63|64|0|cs||0|478!-[VZ$
21952|Lobo|70|70|1|c|H|0|475!:O_i$
5287|Longtooth Howler|43|44|0|||0|121!7`?g%9?Bc%7w?V%9YC;%7r?D$9SC/$9EBs$9_BD$8)?O$9gC.$7I?d$7p?p$8*@%$7g?q$9/B-$9TBk$9MCH$9BB/$8'?=$9WB6$9@BQ$8[>p$9;C%$8'>f$9(A6$95AJ$7f?:$7Y?@$9/?w$7k?K$9%Ak$7z?2$9)AH$8n>p$
5286|Longtooth Runner|40|41|0|||0|121!9y=,%9nH,%:d<e%:k=}%:#?J%9$G@%9dH'%9`H1%9HGV%:Z;s$:O;n$9g<z$;%?L$:7?t$:^=G$:2<.$:&<.$:m=j$9^=d$:/?n$9_=W$:#?f$9E@c$9UHA$:e<&$:U<=$9h=R$:f<I$:l<?$:o<O$:p;{$:`>;$:S>2$:b=,$:8?G$:[>j$:M?L$9jGq$8qGE$9UGb$9^Gg$9TH#$9WGq$:'H($9{H0$:9?U$:2?[$:h=`$9m?N$:O=e$:Z=R$9k?7$:(?0$:A?=$;$>_$:b>F$:c>S$:u>P$:P>h$9f<Q$
521|Lupos|23|23|4|fs||300|34!2-82$2)5:$2(5P$2(5e$215v$2:5{$2/7f$237s$1v8'$1x89$1u8G$2&8W$1{8h$2(8q$2*9/$2)9%$
2923|Mangy Silvermane|41|42|0|ds||0|26!O[1n%O)1[%OJ1a%Oe1L$O923$O022$O62'$OL1D$OA1K$OI19$OR1S$OS1[$Oe1g$O11R$O41K$Ob1u$O81d$OW1y$OD1o$
525|Mangy Wolf|5|6|0|||0|30!4A7R'3g9`'4#7{&3a9j&3t7'%4?94%3{8/%4+96%3w9^%3n93%3[9@%3M9C%3T9q%3P:M%3l7P%3o7^%4I7,%4H7c%4q8J$4a8;$4n81$4_9D$4V9=$4M9'$4K93$4<8r$4E8s$4@9&$468z$449;$4D99$4%9L$4'9s$3v9-$3[91$3d95$3P99$3t9k$3e9n$3k9w$3W9x$3Q:)$3P9o$3G:A$3K:R$3W:T$3I9M$3t7I$3l7/$3r76$3k7?$4O6u$4X7,$4S7&$4I77$4V78$3v7i$4L7i$4^7j$4F7P$
10644|Mist Howler|22|22|4|||600|43!PR?i$O{?-$QD>/$PK?2$
1766|Mottled Worg|11|12|0|bs||0|21!Qe<I%S+:b%Ru;=%Rg;X%Rb;&$Qv<R$Qe<U$RS<6$Qg<k$S':n$Rm:k$R2<;$RA<*$Ra</$RD;r$RE;N$Rw;*$RP;:$R^;4$Rx:{$Rt:V$R};5$Q[<k$Q{<8$R&<J$S(;#$S/;D$S7;/$S);7$RM;D$R6<'$R&<'$RN;#$Ry;G$Ri;G$Rh;P$
25791|Oil-stained Wolf|70|71|0|bD||0|486!1OG$&1wG$&2TG/%0iG6%2*G.$28GU$2+Fw$10FZ$1CG'$1nFv$2)Ff$1)G/$2DG,$26G&$1HFw$1FFS$1)FT$0pG0$0rG;$0xG4$11FL$1wFp$17FU$24Fh$19Fv$10Fn$1@Fo$1>Fd$0rFv$1%Fw$0bFw$0kFr$0jG&$
8211|Old Cliff Jumper|42|42|4|ds||1200|26!O<2R$
30456|Oloh|79|80|1|aD||0|495P!<20W$
2959|Prairie Stalker|7|8|0|c||0|9!A6;F&@c>^%AH;i%@X;7%AB;y%Ae=a%Aq=f%AB<0%Ap=4%>m;3$@T:Y$B<=5$BH<@$>s;D$>Z;D$??;,$AF;A$@E;7$AG;L$AB<E$AU;?$AR<.$Ay<=$?,;C$Ak;y$As>.$@k;?$B9>f$?V:{$B=>@$A?;0$B-;p$A';d$A-;I$?0:s$AB>P$@r>[$AA;[$B'=h$AK;_$@V=T$@`=d$Bd>m$@<:u$Bd<c$AT>b$BU<s$?;:v$Ad;u$AW;r$?K;5$Bx>s$B0<M$@A;$$AK=l$AY>&$>k;T$B(<y$AR<Q$A)<Q$~362!C?>`%BU>Y$
2958|Prairie Wolf|5|6|0|c||0|9!>s>9%@b>N%@&><%?w>N%?J>Q%>s=1%@E=_%>}=}%?;=q%?@;W%>W>l$>j>M$?*>c$>4>p$>?>t$>%>o$>l>d$@P>b$@Y=}$>@>k$>U=b$>k=Q$?L>A$@Q>8$@Y>c$@?>7$@7><$@=>W$@.>S$@b=f$@%=z$?D>W$>s=I$?Q=`$?S>D$?l>O$>W=x$?4=:$@1>&$>}=,$>x<h$?$<p$@9>H$>t=f$?S>#$?N>-$?2>'$?3>P$>{>=$?d>9$?Y>1$?c=p$?A>7$?z>Y$?;>>$?*>*$@N=p$@s>-$?B=g$?,=e$
2960|Prairie Wolf Alpha|9|10|0|c||0|9!?/:C&Bz;Q%C*=2%Bj=@%?+:l%?<:e%@.:d%@%:)%C&:t$C0=)$C$=,$BI;u$Bp<J$Bt=3$DC<Y$D9<2$D4<W$Bw=$$DL<)$Br<%$?::)$Bb;Z$DB<A$D7>E$?-:Z$Bb;H$?@:1$D.<D$Cj?+$CA;W$Bv;4$Bz<k$C%;>$Ck<6$C9;M$D'</$Ce<-$DS<Z$DM<H$CX<D$D4>P$D$=4$Cu=4$C[;o$Cc;X$?f:n$@::g$@::S$CI<a$Cd;M$CT;G$CE;x$DB<P$Dg=U$D>=S$D4=4$CM<4$C?;H$@7:/$?#:R$~362!C@=K$
118|Prowler|9|10|0|ds||0|30!324e(445R'3A4g&3y4(&4G4<&3J57%3B4[%5m59%5m5G%6#5B%4:41%3,4'%3X57$4=5-$5P6,$5[66$5k5i$5e5d$5t5b$6$5Z$5j5T$3V5&$3B51$3K5'$3A5#$3#4h$2z4V$3(4^$2x4H$2p4N$3%4<$3L4r$4G4q$4B4x$4N4W$4N4j$4H5$$4M4v$5g4s$5k5&$5l5-$6%58$4T4L$384p$3&4q$2q47$2y47$3:4*$3E4*$3e44$3g4F$3f3}$4/4,$3z3v$3m3v$4<4$$4K44$3@4#$3E3v$3S3n$
2730|Rabid Crag Coyote|42|43|0|c||0|17!<h-I%<p-Q$<W-O$<_-B$<e-:$
565|Rabid Dire Wolf|20|21|0|a||0|34!1}9-&1d9j%2,9M%2&9V%/t9a$1B9w$1u9I$2>7X$2-7j$2,7}$1w8/$2.8x$267a$1}8)$2/97$2/9,$1r9%$2N6L$2I6C$2P5Y$2I5y$0k9p$0?9q$0O9j$1r9`$1(9u$2F5P$2;5R$
5288|Rabid Longtooth|47|48|0|||0|121!<fE^%>WD_$=#Dw$=,E7$=6EZ$=@EL$<DE$$=/Do$<tDF$<iDm$<<Cj$=iE9$=HEL$<ZDU$=2E0$;hC`$;DCK$<vEr$;tD8$<dE&$;SCh$:tCl$>&D_$>+Df$>ADa$>.Dt$
17669|Rabid Warhound|67|67|0|b||0|D540!8
1509|Ragged Scavenger|2|3|0|||0|20!TO<8%U%<H%Tu<.$TS<)$TL<$$Te<6$Tg<+$U0<?$U0<,$U)<4$To<A$TB<N$T><B$TV<N$TX<A$Tt<N$U)<O$
704|Ragged Timber Wolf|2|2|0|a||0|27!='9;%<`:2$<i:3$<V:)$<e9y$<X9q$<f9_$=#9k$<u9`$<f9O$<n9T$<v9P$<}9W$=$9a$<o9F$
705|Ragged Young Wolf|1|1|0|a||0|27!=/9E+=,93'==9I'=%9J'=097&=.9'%=49,%=49P%=G9d%<x9:%=+9;%=H8u$=N9&$=V9)$=O9b$=;9U$=E9X$=U9j$<e:;$<h:+$<f9p$=,9U$='9f$<x9I$<g9A$<m9=$<x9,$
21956|Rema|66|66|0|b|H|0|475!8q_w$
19458|Ripp|58|59|0|bs||0|465!1)RJ$
29735|Savage Worg|70|70|0|bcD||0|D574!6
9416|Scarshield Worg|53|54|0|cs||0|D229!12
30430|Sentry Worg|77|78|0|abcdD||0|492!;1EC$>>BA$>{AO$=GC($=2BC$
17280|Shattered Hand Warhound|59|59|0|b||0|D543!20
2925|Silvermane Howler|45|46|0|ds||0|26!N>/?$Nn.1$O#.E$Nu.>$On/=$P8.9$On/3$O3/B$O</.$Ng/f$NQ/F$Nb/%$NZ/1$OP/M$NY/Q$Op/R$Nt.X$Nd.V$Nq.d$Od.d$
2926|Silvermane Stalker|47|48|0|bs||0|26!OX,r&OB,@%O;,:%O--{%Nz,-%P#-s%O-+k%N{+l%Nq,#%O_+`$OJ,L$O2-9$Of-F$OE,w$O++v$Ne.<$O>+M$OR-#$Ov,9$O6-K$O9->$OR,O$O3,n$Nj,S$OH-J$P*,x$OU,9$O?,a$O8.5$Om-($Oc-/$OG+o$O_,R$O5,%$O*,z$P$-e$Nd,&$OO->$On-_$O3+V$OF+=$O/-/$OZ..$OZ-@$O^+K$O_,J$NX+y$O:-4$Nl,?$O+,5$N},Q$
2924|Silvermane Wolf|43|44|0|ds||0|26!Ov/u%OZ/v%NV0?%OC/}%OI/l%OV/g$O}0$$Oo0,$O4/d$O@/_$N/0j$Od/y$Nd0$$Ng0+$NN0J$OM1/$O>0k$O<00$OF/e$O90X$O20?$Nv0)$Ni0C$O20v$Nz0t$NW0a$Nd0j$
31233|Sinewy Wolf|78|78|0|dD||0|510!7X9t%7Q9P%7a9W%6Y9-$6e8T$748I$7U8_$7B96$7A8c$7L9R$7A:H$6v9x$6m:#$7r:F$87:l$7=:n$7t:g$7d:{$
9694|Slavering Ember Worg|53|54|0|cs||0|29!8K1Q$7a1r$7f2I$8'2>$7P2b$
3862|Slavering Worg|18|21|1|bs||0|D33!9
5356|Snarler|42|42|4|b||350|121!:V=Y$
1138|Snow Tracker Wolf|6|7|0|||0|27!?d7&)?c7C%?X74%?k76$?q6L$
24677|Spearfang Worg|70|71|0|aD||0|491!(u/q$({0$$).0'$)V/n$(8/4$)G/C$(v/-$(a.{$(a/J$(Y/-$(r/D$(4/K$)//e$)S/H$)L/n$)?/S$(P/a$(i/a$)S/`$
4950|Spot|35|35|0|c|A|0|141!<+1*$
213|Starving Dire Wolf|19|20|0|a||0|34!2@7p%289A%2*8V%0$9d$2X4($2H7a$227x$2@7z$2J7j$1{8J$2K7X$2.8@$2'89$2389$2E7>$2M7H$2E7P$238+$2N77$2;84$2(8,$1v9o$1{9c$1y8}$2#8s$2,8x$2594$2,8e$2K4h$2M4P$2[68$2U62$2T5i$0{9p$2U7,$
1133|Starving Winter Wolf|8|9|0|a||0|27!@.8^%
20748|Thunderlord Dire Wolf|65|66|0|cs||0|475!8C_{$8[_w$8x_s$9-_q$99_h$9F`3$9Y`'$9O`=$9q`$$:&`%$9z`A$:(`@$:5`($:C`4$:o`G$:3_g$9Y_c$9m_L$9T_J$97_O$
1132|Timber|10|10|4|fs||45|27!@'8_%?x8f$
18476|Timber Worg|62|63|0|ds||0|478!-GY-%-RZO%-U[7%-V[&%-uZ3%0a^($-A[>$-i[/$-VZt$-eZu$-^Zm$-nZn$-`Ze$-fZR$-ZZT$-pZC$-gYz$-nZ&$-hY[$-`Ya$-gY3$.8YP$-yZT$.:Zc$.,[.$.7[*$.@Zs$.iY7$.iY-$.lYQ$/&Y[$/<Yg$/'YI$/hYu$/ZYv$/yZ1$/i['$
18477|Timber Worg Alpha|63|64|0|ds||0|478!,1VJ%,{WL%,cWs%-dVc%-+[q%,'V.$,FV$$,5V2$.'V($-yV7$-1VJ$-$V5$,wV`$,MVU$,AV`$,CVq$,;VQ$,6Vc$,4Vm$,>Vz$+xW$$,%W/$,.W&$+rW3$+jV4$+xV:$,%VJ$,-V4$,OVD$-%W4$,jWJ$,tWf$,dWh$,RWi$,=WC$,6WK$,,Wk$,sX<$-*X4$-,X)$-4X7$-9Wy$-<X4$-@X;$-MXB$-RX;$-OWw$-dWU$-oWT$-yWQ$.$WG$-sW6$-aW1$-VW.$-`W&$-HVz$-HW*$-VVj$-9Vv$-kVU$
25675|Tundra Wolf|68|68|0|dD||0|486!-4Js%-2JY%-EJ[%-EJT%-dJ<$-*Ja$->Jd$-LJf$-.JK$-TJ:$-8JJ$-:JR$-JJI$-VJW$-BJI$
24517|Varg|71|71|0|dD||0|491!,O.Y$
29452|Vargul Blighthound|74|75|0|e||0|496!6x4)$7E4p$7c4f$7t4S$6w44$733[$7U4n$7.4w$7k4_$7h4B$744C$7*4W$7?4y$774r$7&4M$6h4=$~496P!7E4H$7/4E$7k4W$7X4.$7c3z$7Q4%$7@42$
2681|Vilebranch Raiding Wolf|50|51|0|b||0|26!ME-3%MT-3%NL-G%M_-J%M0-($MD-*$M_-;$
2680|Vilebranch Wolf Pup|46|47|0|b||0|26!N',F%N*,c%NI.y$NK.g$N-.f$NR.S$NE._$N:/)$NJ,s$N3,s$Mv,R$N4,C$
24128|Wild Worg|68|69|0|bD||0|491!,.'k%,9'b$,>'t$,C(&$,Q'e$,C'm$,8'T$,6'y$,K's$,5'j$
1131|Winter Wolf|7|8|0|a||0|27!?Z7#&@-7-&@28`&@*7&%?q6V%?x8b%@*8`%?{7.$@*8W$?Z7D$?M60$?E66$?-6A$
24076|Winterskorn Worg|68|69|0|aD||0|491!)),`$*<,K$-1+9$+z-$$,2,'$,a++$,7)s$*s-G$*Q,l$-5*R$*{-o$-&*%$,E,n$
1765|Worg|10|11|0|bs||0|21!S=:D%S@9s%S;9y%S39o%S@:;%S(:4%S4:D%S59e%Oz<n$Oi<^$Rr:B$Rx:8$OX<y$S3:P$Rs:N$S,:'$S::1$S-;4$Ox<E$P.<U$~20!SF9h%SR:+$
923|Young Black Ravager|23|24|0|bs||0|34!/b6V%1p5A%0)6H%/l8_$/Z8T$/J8l$068O$/K9/$/M7A$047*$018i$0,9>$/^7$$/R6_$/g9;$/X8c$0*8N$078?$/{8Z$/t6o$/H8}$0*7k$/c6a$/o7$$0-7V$0+6v$0883$/u8{$/l7E$255X$026N$2#5Q$096A$0,6U$006g$0?6+$0F6#$
1508|Young Scavenger|1|1|0|||0|20!T2<a$T)<Y$U3<x$T4<Q$TK=($T{<J$U(<R$U$<m$Tw<s$TY<y$T[=/$T,=5$T3=0$T?=0$TF=6$TT=($Tf<{$Tn<n$
#42|Worm|Ability_Hunter_Pet_Worm|1|1|55754|28
11789|Deep Borer|46|47|0|df||0|D349!98
11741|Dredge Crusher|57|58|0|d||0|261!2WB6%1uAL%28A<%1n@H%1V?s%2LC6$2`BF$19Av$20Ah$2cAn$3gBG$1z@J$1uAg$1[At$2$AC$1PAx$3#BF$2dB7$2rBb$2aAw$31C.$2^B;$2dB/$2}C)$3PA}$2vAf$2pBI$3$AX$3/AS$2rB<$17AY$2(@=$1IAK$3*Al$2rAy$2{B2$1nA:$3gBU$1@A$$1YAJ$25@q$2iC1$1SA($2G@m$2DAv$2@A0$2-A1$1RAA$1H>u$1d@F$1N>z$1a@3$1J?w$1l@($1A?v$1n?f$19@&$1R?g$1b?M$1I@H$
11740|Dredge Striker|55|56|0|d||0|261!3G?4%4RAV$4DAh$4H??$4h?T$3(>-$31=y$3Q>[$3f?$$3cAK$4@@2$4S?7$3[Am$3IAj$3zA{$3sAn$3sB+$4S?B$4D@*$4H?q$4L?y$3S>F$4Y@&$4f?4$4*>t$4`?_$4H?`$4g?s$4p?j$3I>7$3cAA$32@i$30@{$3<A>$3:AS$2}A'$2o>K$2w>B$2M>P$2[>c$2`>q$2n?8$3+?%$2v>h$2}>r$4/?*$41>m$3m?;$3Q?D$3Z?H$4,?F$45?p$44?}$3I?p$4#?Y$4-?W$3s?R$3b?a$3I?f$3R?i$
11320|Earthborer|13|14|1|c||0|D389!11
14477|Grubthor|58|58|4|h||350|261!09@k$
26293|Hulking Jormungar|73|74|1|fv||0|488!4g9$$4{9=$4j98$4o9I$4V9T$4P9[$4u9i$
26358|Ice Heart Jormungar Feeder|72|72|0|fv||0|488!58:e&529<$4v8x$4t:+$549V$5<:E$5+:f$5?:T$5Q9F$51:l$5(8}$5?:s$5I:b$5?:i$~510!5w:F$
26359|Ice Heart Jormungar Spawn|72|72|0|fv||0|488!57:I&4{:f%5B:w%5G:m%5N:`$
30148|Infesting Jormungar|80|80|0|fv||0|495!=z41$={4%$=q4$$=c4&$<y4<$<u44$=#41$='4&$=43v$==4($=P4:$=a4<$
5226|Murk Worm|47|48|1|a||0|D109!12
14237|Oozeworm|38|38|4|h||3000|141!:T5d$
29605|Ravenous Jormungar|79|80|0|fv||0|495!;f2k';^2S&;u2T%<'2c%<$2l%;x2c%;g2W$;v2q$;q2^$<.2l$~495P!;f2k';q2c%<$2l%<'2c%;X2Q$<.2l$;m2U$;v2U$;v2q$;x2c$;m2($
30422|Roaming Jormungar|79|80|0|fv||0|495P!;R2W%;a2#$;E2W$;S2l$;@2c$;T2=$;G2K$;=2N$;O2`$;q29$;W21$;c2B$;U2J$;q1w$
11787|Rock Borer|40|41|0|g||0|101!C.FQ&BvF7&B}FH%C#FY$C-FF$
11788|Rock Worm|41|42|0|g||0|101!C#FK%C*FY%BxFA%C'F;%C9FC$BnF7$
29390|Snowdrift Jormungar|79|80|0|fv||0|495!?$9&$?A9$$=q7A$>j89$>I8Q$=M7P$>E83$=y8>$=p7{$
25454|Tundra Crawler|70|70|0|fv||0|486!1`CC%2.C_$2jDe$2=CX$2GDE$32D_$
]==]
