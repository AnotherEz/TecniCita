"""Genera las escenas de HyperFrames a partir de guion.json, la voz y las marcas de la grabacion."""
import html
import json
import os
import subprocess

BASE = os.path.dirname(os.path.abspath(__file__))
FFPROBE = os.environ.get(
    "FFPROBE",
    r"C:\Users\Aicult'D\AppData\Local\Microsoft\WinGet\Packages"
    r"\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.0.2-full_build\bin\ffprobe.exe",
)
VELOCIDAD_MAXIMA = 1.8
VELOCIDAD_MINIMA = 0.7
CARPETAS_CAPAS = [
    "lib/modelos",
    "lib/datos",
    "lib/servicios",
    "lib/proveedores",
    "lib/pantallas · lib/widgets",
]


def duracion(ruta):
    salida = subprocess.run(
        [FFPROBE, "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", ruta],
        capture_output=True, text=True,
    ).stdout.strip()
    return float(salida)


def esc(texto):
    return html.escape(texto, quote=True)


def num(valor):
    return ("%.2f" % valor).rstrip("0").rstrip(".")


ESTILO = """
    #root { position: absolute; inset: 0; background: linear-gradient(135deg, #EFF6FF 0%, #DBEAFE 100%);
      font-family: 'Open Sans', sans-serif; color: #0F172A; overflow: hidden; }
    .franja { position: absolute; left: 0; top: 0; bottom: 0; width: 18px; background: #1E40AF; }
    .marca { position: absolute; right: 120px; top: 70px; font-family: 'Montserrat', sans-serif; font-weight: 800;
      font-size: 26px; color: #1E40AF; letter-spacing: 0.02em; }
    .tel { position: absolute; left: 210px; top: 76px; width: 433px; height: 928px; border-radius: 56px;
      background: #0B1220; box-shadow: 0 30px 70px rgba(30, 64, 175, 0.38); }
    .pant { position: absolute; left: 14px; top: 14px; width: 405px; height: 900px; border-radius: 44px; overflow: hidden; background: #fff; }
    .texto { position: absolute; left: 790px; top: 190px; width: 900px; }
    .kicker { font-family: 'Montserrat', sans-serif; font-weight: 700; font-size: 26px; color: #F97316;
      letter-spacing: 0.08em; text-transform: uppercase; margin-bottom: 18px; }
    h2 { font-family: 'Montserrat', sans-serif; font-weight: 800; font-size: 74px; line-height: 1.08; color: #1E3A8A; margin-bottom: 44px; }
    ul { list-style: none; }
    li { display: flex; align-items: center; gap: 22px; font-size: 42px; font-weight: 600; line-height: 1.25;
      margin-bottom: 26px; color: #0F172A; }
    li .punto { flex: none; width: 16px; height: 16px; border-radius: 50%; background: #F97316; }
"""


def pie(escena, indice, total):
    return ('<div class="marca" id="%s-marca">TecniCita · %d/%d</div>' % (escena["id"], indice, total))


def animar_texto(escena, cantidad):
    narr = escena["narr"]
    paso = max(0.8, (narr - 1.6) / max(cantidad, 1))
    lineas = [
        'tl.fromTo("#%s-k", { opacity: 0, y: 20 }, { opacity: 1, y: 0, duration: 0.4, ease: "power3.out" }, 0.1);' % escena["id"],
        'tl.fromTo("#%s-t", { opacity: 0, y: 34 }, { opacity: 1, y: 0, duration: 0.5, ease: "power3.out" }, 0.25);' % escena["id"],
    ]
    for i in range(cantidad):
        lineas.append(
            'tl.fromTo("#%s-b%d", { opacity: 0, x: 46 }, { opacity: 1, x: 0, duration: 0.45, ease: "power3.out" }, %s);'
            % (escena["id"], i, num(1.0 + i * paso))
        )
    return "\n      ".join(lineas)


def lista(escena):
    items = []
    for i, texto in enumerate(escena["bullets"]):
        items.append(
            '<li id="%s-b%d"><span class="punto"></span><span>%s</span></li>' % (escena["id"], i, esc(texto))
        )
    return "\n          ".join(items)


def plantilla(escena, cuerpo, animacion, estilo_extra=""):
    return """<template>
  <style>%s%s
  </style>
  <div id="root" data-composition-id="%s" data-width="1920" data-height="1080">
    <div class="franja"></div>
%s
  </div>
  <script>
    const tl = gsap.timeline({ paused: true });
      %s
    window.__timelines = window.__timelines || {};
    window.__timelines["%s"] = tl;
  </script>
</template>
""" % (ESTILO, estilo_extra, escena["id"], cuerpo, animacion, escena["id"])


def escena_telefono(escena, indice, total):
    video = """    <div class="tel" id="%(id)s-tel"><div class="pant">
      <video id="%(id)s-video" class="clip" src="assets/%(archivo)s" data-start="0" data-duration="%(clip)s"
        data-media-start="%(inicio)s" data-playback-rate="%(rate)s" muted playsinline
        style="position:absolute;left:0;top:0;width:405px;height:900px;object-fit:cover"></video>
    </div></div>""" % {
        "id": escena["id"], "archivo": escena["archivo"], "clip": num(escena["clip"]),
        "inicio": num(escena["ini"]), "rate": num(escena["rate"]),
    }
    texto = """    <div class="texto">
      <div class="kicker" id="%(id)s-k">Escena %(n)d</div>
      <h2 id="%(id)s-t">%(titulo)s</h2>
      <ul>
          %(lista)s
      </ul>
    </div>
    %(pie)s""" % {
        "id": escena["id"], "n": indice, "titulo": esc(escena["titulo"]), "lista": lista(escena),
        "pie": pie(escena, indice, total),
    }
    animacion = 'tl.fromTo("#%s-tel", { opacity: 0, x: -50 }, { opacity: 1, x: 0, duration: 0.6, ease: "power3.out" }, 0);\n      %s' % (
        escena["id"], animar_texto(escena, len(escena["bullets"])))
    return plantilla(escena, video + "\n" + texto, animacion)


def escena_titulo(escena, indice, total):
    estilo = """
    .logo { position: absolute; left: 190px; top: 150px; width: 330px; height: 330px; border-radius: 74px;
      box-shadow: 0 30px 70px rgba(30, 64, 175, 0.35); }
    .grande { position: absolute; left: 190px; top: 520px; width: 900px; }
    .grande .nombre { font-family: 'Montserrat', sans-serif; font-weight: 800; font-size: 130px; color: #1E40AF; line-height: 1; }
    .grande .sub { margin-top: 26px; font-size: 38px; line-height: 1.3; color: #334155; max-width: 780px; }
    .equipo { position: absolute; left: 1130px; top: 190px; width: 650px; background: #fff; border-radius: 36px;
      padding: 46px 48px; box-shadow: 0 24px 60px rgba(30, 64, 175, 0.18); }
    .equipo h3 { font-family: 'Montserrat', sans-serif; font-weight: 800; font-size: 34px; color: #F97316;
      letter-spacing: 0.06em; text-transform: uppercase; margin-bottom: 30px; }
    .integrante { display: flex; align-items: center; gap: 22px; margin-bottom: 26px; font-size: 33px; font-weight: 600; }
    .integrante .ini { flex: none; width: 66px; height: 66px; border-radius: 50%; background: #DBEAFE; color: #1E40AF;
      font-family: 'Montserrat', sans-serif; font-weight: 800; font-size: 25px; display: flex; align-items: center; justify-content: center; }
    """
    integrantes = []
    for i, nombre in enumerate(escena["bullets"]):
        partes = nombre.split(" ")
        iniciales = partes[2][0] + partes[0][0]
        integrantes.append(
            '<div class="integrante" id="%s-b%d"><div class="ini">%s</div><div>%s</div></div>'
            % (escena["id"], i, iniciales, esc(nombre))
        )
    cuerpo = """    <img class="logo" id="%(id)s-logo" src="assets/logo.png" />
    <div class="grande" id="%(id)s-g">
      <div class="nombre">%(titulo)s</div>
      <div class="sub">%(sub)s</div>
    </div>
    <div class="equipo" id="%(id)s-e">
      <h3>Equipo de desarrollo</h3>
      %(lista)s
    </div>""" % {
        "id": escena["id"], "titulo": esc(escena["titulo"]), "sub": esc(escena["subtitulo"]),
        "lista": "\n      ".join(integrantes),
    }
    lineas = [
        'tl.fromTo("#%s-logo", { opacity: 0, scale: 0.85 }, { opacity: 1, scale: 1, duration: 0.7, ease: "power3.out" }, 0.1);' % escena["id"],
        'tl.fromTo("#%s-g", { opacity: 0, y: 36 }, { opacity: 1, y: 0, duration: 0.6, ease: "power3.out" }, 0.5);' % escena["id"],
        'tl.fromTo("#%s-e", { opacity: 0, x: 60 }, { opacity: 1, x: 0, duration: 0.6, ease: "power3.out" }, 1.0);' % escena["id"],
    ]
    for i in range(len(escena["bullets"])):
        lineas.append(
            'tl.fromTo("#%s-b%d", { opacity: 0, x: 30 }, { opacity: 1, x: 0, duration: 0.45, ease: "power3.out" }, %s);'
            % (escena["id"], i, num(4.2 + i * 1.5))
        )
    return plantilla(escena, cuerpo, "\n      ".join(lineas), estilo)


def escena_texto(escena, indice, total):
    estilo = """
    .logo2 { position: absolute; left: 1230px; top: 250px; width: 470px; height: 470px; border-radius: 100px;
      box-shadow: 0 30px 70px rgba(30, 64, 175, 0.32); }
    .texto { left: 190px; top: 210px; width: 960px; }
    """
    cuerpo = """    <div class="texto">
      <div class="kicker" id="%(id)s-k">Escena %(n)d</div>
      <h2 id="%(id)s-t">%(titulo)s</h2>
      <ul>
          %(lista)s
      </ul>
    </div>
    <img class="logo2" id="%(id)s-logo" src="assets/logo.png" />
    %(pie)s""" % {
        "id": escena["id"], "n": indice, "titulo": esc(escena["titulo"]), "lista": lista(escena),
        "pie": pie(escena, indice, total),
    }
    animacion = 'tl.fromTo("#%s-logo", { opacity: 0, x: 60 }, { opacity: 1, x: 0, duration: 0.7, ease: "power3.out" }, 0.4);\n      %s' % (
        escena["id"], animar_texto(escena, len(escena["bullets"])))
    return plantilla(escena, cuerpo, animacion, estilo)


def escena_capas(escena, indice, total):
    estilo = """
    .texto { left: 190px; top: 260px; width: 560px; }
    .texto h2 { font-size: 80px; }
    .pila { position: absolute; left: 860px; top: 140px; width: 860px; }
    .capa { display: flex; align-items: center; justify-content: space-between; height: 132px; margin-bottom: 20px;
      border-radius: 26px; padding: 0 44px; color: #fff; box-shadow: 0 14px 34px rgba(30, 64, 175, 0.22); }
    .capa .nom { font-family: 'Montserrat', sans-serif; font-weight: 800; font-size: 40px; }
    .capa .car { font-family: 'JetBrains Mono', monospace; font-size: 25px; opacity: 0.92; }
    """
    colores = ["#60A5FA", "#3B82F6", "#2563EB", "#1D4ED8", "#1E3A8A"]
    capas = []
    for i, texto in enumerate(escena["bullets"]):
        capas.append(
            '<div class="capa" id="%s-b%d" style="background:%s"><span class="nom">%s</span><span class="car">%s</span></div>'
            % (escena["id"], i, colores[i], esc(texto), esc(CARPETAS_CAPAS[i]))
        )
    cuerpo = """    <div class="texto">
      <div class="kicker" id="%(id)s-k">Escena %(n)d</div>
      <h2 id="%(id)s-t">%(titulo)s</h2>
    </div>
    <div class="pila">
      %(capas)s
    </div>
    %(pie)s""" % {
        "id": escena["id"], "n": indice, "titulo": esc(escena["titulo"]), "capas": "\n      ".join(capas),
        "pie": pie(escena, indice, total),
    }
    narr = escena["narr"]
    paso = max(0.9, (narr - 2.2) / len(escena["bullets"]))
    lineas = [
        'tl.fromTo("#%s-k", { opacity: 0, y: 20 }, { opacity: 1, y: 0, duration: 0.4, ease: "power3.out" }, 0.1);' % escena["id"],
        'tl.fromTo("#%s-t", { opacity: 0, y: 34 }, { opacity: 1, y: 0, duration: 0.5, ease: "power3.out" }, 0.25);' % escena["id"],
    ]
    for i in range(len(escena["bullets"])):
        lineas.append(
            'tl.fromTo("#%s-b%d", { opacity: 0, y: 40 }, { opacity: 1, y: 0, duration: 0.5, ease: "power3.out" }, %s);'
            % (escena["id"], i, num(1.2 + i * paso))
        )
    return plantilla(escena, cuerpo, "\n      ".join(lineas), estilo)


def escena_cierre(escena, indice, total):
    estilo = """
    .logo2 { position: absolute; left: 1330px; top: 330px; width: 380px; height: 380px; border-radius: 84px;
      box-shadow: 0 30px 70px rgba(30, 64, 175, 0.32); }
    .texto { left: 190px; top: 190px; width: 1060px; }
    li { font-size: 40px; }
    """
    cuerpo = """    <div class="texto">
      <div class="kicker" id="%(id)s-k">Cierre</div>
      <h2 id="%(id)s-t">%(titulo)s</h2>
      <ul>
          %(lista)s
      </ul>
    </div>
    <img class="logo2" id="%(id)s-logo" src="assets/logo.png" />
    %(pie)s""" % {
        "id": escena["id"], "titulo": esc(escena["titulo"]), "lista": lista(escena),
        "pie": pie(escena, indice, total),
    }
    animacion = 'tl.fromTo("#%s-logo", { opacity: 0, x: 60 }, { opacity: 1, x: 0, duration: 0.7, ease: "power3.out" }, 0.4);\n      %s' % (
        escena["id"], animar_texto(escena, len(escena["bullets"])))
    return plantilla(escena, cuerpo, animacion, estilo)


def main():
    guion = json.load(open(os.path.join(BASE, "guion.json"), encoding="utf-8"))
    marcas = json.load(open(os.path.join(BASE, "assets", "marcas.json")))
    duracion_video = {}
    escenas = []
    cursor = 0.0
    for escena in guion:
        escena = dict(escena)
        escena["narr"] = duracion(os.path.join(BASE, "assets", "voz", escena["id"] + ".wav"))
        objetivo = escena["narr"] + 0.9
        if escena["tipo"] == "telefono":
            marca = marcas[escena["id"]]
            archivo = marca["archivo"]
            if archivo not in duracion_video:
                duracion_video[archivo] = duracion(os.path.join(BASE, "assets", archivo))
            ini = marca["inicio"]
            fin = min(marca["fin"], duracion_video[archivo] - 0.05)
            accion = fin - ini
            dur_escena = max(objetivo, accion / VELOCIDAD_MAXIMA)
            rate = max(accion / dur_escena, VELOCIDAD_MINIMA)
            escena.update(archivo=archivo, ini=ini, rate=rate, clip=min(dur_escena, accion / rate))
        else:
            dur_escena = objetivo
            if escena["tipo"] == "titulo":
                dur_escena += 3.0
        escena["inicio_global"] = cursor
        escena["dur"] = dur_escena
        escenas.append(escena)
        cursor += dur_escena
    total = cursor

    carpeta = os.path.join(BASE, "compositions")
    os.makedirs(carpeta, exist_ok=True)
    hosts = []
    audios = []
    generadores = {
        "telefono": escena_telefono, "titulo": escena_titulo, "texto": escena_texto,
        "capas": escena_capas, "cierre": escena_cierre,
    }
    for indice, escena in enumerate(escenas, start=1):
        contenido = generadores[escena["tipo"]](escena, indice, len(escenas))
        open(os.path.join(carpeta, escena["id"] + ".html"), "w", encoding="utf-8").write(contenido)
        hosts.append(
            '    <div id="%(id)s" data-composition-id="%(id)s" data-composition-src="compositions/%(id)s.html"\n'
            '      data-start="%(ini)s" data-duration="%(dur)s" data-track-index="1" data-track-kind="graphics"\n'
            '      data-width="1920" data-height="1080"></div>'
            % {"id": escena["id"], "ini": num(escena["inicio_global"]), "dur": num(escena["dur"])}
        )
        audios.append(
            '    <audio id="voz-%(id)s" src="assets/voz/%(id)s.wav" data-start="%(ini)s" data-duration="%(narr)s"\n'
            '      data-track-index="2" data-volume="1"></audio>'
            % {"id": escena["id"], "ini": num(escena["inicio_global"] + 0.35), "narr": num(escena["narr"])}
        )

    index = """<!doctype html>
<html lang="es" data-resolution="landscape">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=1920, height=1080" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
    <style>
      * { margin: 0; padding: 0; box-sizing: border-box; }
      html, body { margin: 0; width: 1920px; height: 1080px; overflow: hidden; background: #EFF6FF; }
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="%s" data-width="1920" data-height="1080">
%s
%s
    </div>
    <script>
      window.__timelines = window.__timelines || {};
      const tl = gsap.timeline({ paused: true });
      window.__timelines["main"] = tl;
      tl.seek(0);
    </script>
  </body>
</html>
""" % (num(total), "\n".join(hosts), "\n".join(audios))
    open(os.path.join(BASE, "index.html"), "w", encoding="utf-8").write(index)
    print("Escenas:", len(escenas), "| duracion total: %.1f s (%.0f:%02d)" % (total, total // 60, total % 60))
    for escena in escenas:
        print(escena["id"], escena["tipo"], "inicio %.1f" % escena["inicio_global"], "dur %.1f" % escena["dur"],
              ("rate %.2f" % escena["rate"]) if "rate" in escena else "")


if __name__ == "__main__":
    main()
