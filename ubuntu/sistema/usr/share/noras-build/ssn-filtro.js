/* Nora's Build: filtro para Social Stream Ninja (chat en pantalla y voz TTS). Todo local, no envía nada.
   - Nombres: la voz los lee sin números ni símbolos (xX_K1ll3r_99 → "x killr"); si no queda nada, lee solo el mensaje.
   - No muestra ni lee: insultos y groserías (español e inglés), links, y mensajes en alfabetos no latinos (árabe, cirílico, etc.).
   - Se configura en la URL de la fuente: &nflatino=0 (permite otros alfabetos), &nfinsultos=0, &nflinks=0, &nfnombres=0,
     &nfpalabras=palabra1,palabra2 (bloquear más palabras). */
(function () {
	var q = new URLSearchParams(location.search), on = function (k) { return q.get(k) !== "0"; };
	var MALAS = ("weon,weona,weones,hueon,huevon,culiao,culiado,culia,conchetumare,conchetumadre,ctm,csm,chucha,maraco,maraca,"
		+ "aweonao,aweonado,sacowea,pichula,puta,puto,putos,putas,putita,hdp,hijueputa,hijoputa,malparido,gonorrea,"
		+ "pendejo,pendeja,cabron,cabrona,mierda,verga,vergas,joto,maricon,marica,mariconazo,zorra,perra,coño,gilipollas,"
		+ "imbecil,idiota,estupido,estupida,mongolico,mongolica,subnormal,culero,culera,chinga,chingada,"
		+ "chingatumadre,pinche,ojete,mamon,mamaguevo,mamahuevo,mmg,cagon,culo,tetas,pene,vagina,violar,violacion,suicidate,matate,"
		+ "fuck,fucker,fucking,motherfucker,mf,shit,bitch,bitches,asshole,dick,cock,pussy,cunt,whore,slut,bastard,retard,retarded,"
		+ "fag,faggot,nigger,nigga,niga,kys,porn,porno,nazi,hitler").split(",");
	(q.get("nfpalabras") || "").split(",").forEach(function (w) { w = w.trim().toLowerCase(); if (w) MALAS.push(w); });
	var NO_LATINO = /[Ͱ-ϿЀ-ԯ԰-֏֐-׿؀-ۿ܀-ࣿऀ-෿฀-࿿က-႟Ⴀ-ჿᄀ-ᇿሀ-᎟ក-៿぀-ヿ㄀-ㇿ㐀-鿿가-힯יִ-﷿ﹰ-﻿]/;
	var LINK = /(https?:\/\/|www\.|\b[a-z0-9-]+\.(com|net|org|gg|ly|ru|xyz|io|tv|me|co|link|site|shop|click)\b|discord\.gg)/i;
	var FANCY = {"ᴀ": "a", "ʙ": "b", "ᴄ": "c", "ᴅ": "d", "ᴇ": "e", "ꜰ": "f", "ɢ": "g", "ʜ": "h", "ɪ": "i", "ᴊ": "j", "ᴋ": "k", "ʟ": "l", "ᴍ": "m", "ɴ": "n", "ᴏ": "o", "ᴘ": "p", "ǫ": "q", "ʀ": "r", "ꜱ": "s", "ᴛ": "t", "ᴜ": "u", "ᴠ": "v", "ᴡ": "w", "ʏ": "y", "ᴢ": "z", "ᗩ": "A", "ᗷ": "B", "ᑕ": "C", "ᗪ": "D", "ᗴ": "E", "ᖴ": "F", "ᘜ": "G", "ᕼ": "H", "ᒍ": "J", "ᒪ": "L", "ᗰ": "M", "ᑎ": "N", "ᑭ": "P", "ᑫ": "Q", "ᖇ": "R", "ᔕ": "S", "ᑌ": "U", "ᐯ": "V", "ᗯ": "W", "᙭": "X", "ᘔ": "Z", "Λ": "A", "ß": "B", "Ɛ": "E", "Ŧ": "T", "Ø": "O", "ø": "o", "Ð": "D", "đ": "d", "ħ": "h", "ł": "l", "Ł": "L", "ŧ": "t", "ƒ": "f", "Ƒ": "F", "ɐ": "a", "ǝ": "e", "ɹ": "r", "ʇ": "t", "ʎ": "y", "ɯ": "m"};
	function fancy(t) { return String(t || "").normalize("NFKC").replace(/[\s\S]/gu, function (c) { return FANCY[c] || c; }); }
	function limpio(t) { t = String(t || "").normalize("NFKC"); return t.replace(/[\s\S]/gu, function (c) { return FANCY[c] || c; }).normalize("NFD").replace(/[\u0300-\u036f]/g, "").normalize("NFC"); }
	function plano(h) { var d = document.createElement("div"); d.innerHTML = String(h || ""); return d.textContent || ""; }
	function norm(t) {
		return limpio(t).toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")
			.replace(/[0]/g, "o").replace(/[1!|]/g, "i").replace(/3/g, "e").replace(/[4@]/g, "a").replace(/[5$]/g, "s").replace(/7/g, "t")
			.replace(/[^a-zñ]+/g, " ").replace(/(.)\1{2,}/g, "$1$1");
	}
	function malo(msg) {
		var t = plano(msg); if (!t.trim()) return false;
		if (on("nflatino") && NO_LATINO.test(t)) return true;
		if (on("nflinks") && LINK.test(t)) return true;
		if (on("nfinsultos")) {
			var n = " " + norm(t).replace(/\s+/g, " ") + " ", junto = n.replace(/ /g, ""), letras = /( [a-zñ]){3,} /.test(n);
			for (var i = 0; i < MALAS.length; i++) {
				var w = MALAS[i];
				if (n.indexOf(" " + w + " ") >= 0) return true;
				if ((w.length >= 6 || letras) && junto.indexOf(w) >= 0) return true;   // "c o n c h e t u m a r e", "w.e.o.n.e.s"
			}
		}
		return false;
	}
	function nombre(n) {
		var L = { "0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "9": "g" };
		var t = limpio(plano(n)).replace(/([A-Za-z])([0134579]+)(?=[A-Za-z])/g, function (m, a, d) { return a + d.replace(/./g, function (c) { return L[c]; }); }).replace(/[^A-Za-zÀ-ÖØ-öø-ÿÑñ ]+/g, " ").replace(/\s+/g, " ").trim();
		return t.length >= 2 ? t : "";
	}
	window.norasFiltro = { malo: malo, nombre: nombre };

	function envolver() {
		var listo = 0;
		if (window.TTS && TTS.speechMeta && !TTS.speechMeta.noras) {
			var orig = TTS.speechMeta;
			TTS.speechMeta = function (data, allow) {
				if (data && !data.hasDonation && malo(data.chatmessage)) return;
				if (data && data.chatname && on("nfnombres")) { data = Object.assign({}, data); data.chatname = nombre(data.chatname); }
				if (data && data.chatmessage && on("nfnombres")) { data = Object.assign({}, data); data.chatmessage = fancy(data.chatmessage); }
				return orig.apply(this, [data].concat([].slice.call(arguments, 1)));
			};
			TTS.speechMeta.noras = 1; listo++;
		}
		if (typeof window.processData === "function" && !window.processData.noras) {
			var pd = window.processData;
			window.processData = function (data) {
				if (data && !data.hasDonation && !data.event && malo(data.chatmessage)) return;
				return pd.apply(this, arguments);
			};
			window.processData.noras = 1; listo++;
		}
		return listo;
	}
	envolver(); var n = 0, iv = setInterval(function () { envolver(); if (++n > 40) clearInterval(iv); }, 250);
})();
