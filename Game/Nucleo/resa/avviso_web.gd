extends RefCounted
## Solo nel browser: un avviso in HTML sopra il gioco mentre un livello si prepara. La prima volta WebGL compila
## tutti gli shader insieme e la pagina resta ferma anche mezzo minuto: un testo della pagina (non del motore)
## resta a schermo anche a pagina ferma, così non sembra un gioco bloccato.
##   AVVISO_WEB.mostra()      (caricamento.gd, prima di chiedere la scena)
##   AVVISO_WEB.nascondi()    (livello_base.gd, dopo i primi fotogrammi disegnati)

const TESTO := "<div style=\"font:600 30px 'Barlow Condensed',sans-serif;letter-spacing:.12em;color:#e8dcc0\">PREPARING THE TOWER</div><div style=\"margin-top:14px;font:17px/1.5 sans-serif;color:#a9a493;max-width:560px\">The first time, the browser compiles every shader at once: the page can freeze for up to a minute. Please wait, it only happens once.</div><div style=\"margin-top:12px;font:15px/1.5 sans-serif;color:#c8873e;max-width:560px\">For the complete, smooth game, download Sector 7 for Windows or macOS.</div>"


static func mostra() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""(function(){var d=document.getElementById('avviso-s7');if(!d){d=document.createElement('div');d.id='avviso-s7';
d.style.cssText='position:fixed;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:24px;background:#000;z-index:10;pointer-events:none';
document.body.appendChild(d);}d.innerHTML=%s;d.style.display='flex';})();""" % JSON.stringify(TESTO))


static func nascondi() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("(function(){var d=document.getElementById('avviso-s7');if(d)d.style.display='none';})();")
