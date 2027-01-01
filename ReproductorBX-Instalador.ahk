#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
;@Ahk2Exe-SetName Reproductor BX
;@Ahk2Exe-SetDescription Instalador de Reproductor BX
;@Ahk2Exe-SetCompanyName EsqueletonBX
;@Ahk2Exe-SetCopyright © 2026 EsqueletonBX
;@Ahk2Exe-SetVersion 1.1.0
;@Ahk2Exe-SetMainIcon ReproductorBX.ico
; ══════════════════════════════════════════════════════════════════════
;  INSTALADOR DE REPRODUCTOR MODERNO  ·  AutoHotkey v2.0.35
;
;  Para generarlo:
;   1. Compilá ReproductorBX.ahk  →  ReproductorBX.exe
;   2. Dejá en la misma carpeta: ReproductorBX-Instalador.ahk, ReproductorBX.exe y ReproductorBX.ico
;   3. Compilá ReproductorBX-Instalador.ahk   →  ReproductorBX-Instalador.exe  (es el único archivo que se comparte)
;
;  Instala solo para el usuario actual, así que no pide permisos de administrador.
;  Parámetros:  /silencioso   instala o actualiza sin mostrar nada
;               /abrir        con /silencioso, abre el programa al terminar
;               /desinstalar  desinstala  (con /silencioso, sin preguntar)
; ══════════════════════════════════════════════════════════════════════

; ── Datos del programa: para otra app alcanza con cambiar esto y el FileInstall de Copia() ──
global APP := "Reproductor BX"
global VERSION := "1.2.0"                  ; subila en cada versión nueva, igual que arriba
global EDITOR := "EsqueletonBX"
global CLAVE := "ReproductorBX"         ; nombre interno: no lo cambies entre versiones
global EXE := "ReproductorBX.exe"
global DATOS := A_AppData "\ReproductorBX"   ; ajustes, biblioteca y listas. La música y los videos nunca se tocan

global CARPETA := EnvGet("LOCALAPPDATA") "\Programs\" APP
global REG_APP := "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\" CLAVE
global REG_INICIO := "HKCU\Software\Microsoft\Windows\CurrentVersion\Run"
global ACCESO_MENU := A_Programs "\" APP ".lnk", ACCESO_ESCR := A_Desktop "\" APP ".lnk"

; el instalador sale en el idioma de Windows: español si Windows está en español, si no en inglés
global INGLES := (DllCall("GetUserDefaultUILanguage", "ushort") & 0x3FF) != 0x0A
Tx(es, en) => INGLES ? en : es
; lo que cambia en Windows y lo que se conecta a internet: se muestra antes de instalar
global AVISO := Tx("Se suma a «Abrir con» de la música y los videos, sin cambiar el programa que los abre. Busca actualizaciones en GitHub, sin mandar datos tuyos, y se puede apagar en Ajustes.", "It adds itself to “Open with” for music and video files, without changing the app that opens them. It looks for updates on GitHub without sending personal data, and you can turn it off in Settings.")
global PRIVACIDAD := "https://esqueletonbx.github.io/privacidad.html"
global CLASES := "HKCU\Software\Classes\", CAP := "Software\ReproductorBX\Capabilities"
global CLAVES_VIEJAS := [["ReproductorModerno", "ReproductorModerno.exe", "Reproductor Moderno"]]     ; cómo se llamaba antes
global DIRICO := CARPETA "\iconos"        ; uno por formato, los dibuja la clase Iconos
silencioso := false, abrir := false, quitar := A_ScriptName = "Desinstalar.exe"
for a in A_Args {
    if (a = "/silencioso")
        silencioso := true
    else if (a = "/abrir")
        abrir := true
    else if (a = "/desinstalar")
        quitar := true
}
if silencioso {
    try {
        if quitar
            Desinstala(false)
        else
            Instala(FileExist(ACCESO_ESCR) != "")
        mal := 0
    } catch
        mal := 1
    if (abrir && !quitar && FileExist(CARPETA "\" EXE))      ; vuelve a abrir el programa después de actualizarlo solo
        try Run('"' CARPETA "\" EXE '"', CARPETA)
    ExitApp(mal)
}
Ventana.Abre(quitar)

; ══════════════════════════ INSTALAR ══════════════════════════════════
Instala(escritorio) {
    if !A_IsCompiled
        throw Error("Compilá ReproductorBX-Instalador.ahk antes de usarlo")
    DirCreate(CARPETA)
    global estabaAbierto := CierraApp()                     ; si estaba abierto, se vuelve a abrir al terminar
    QuitaAnterior()
    if QuitaNombreViejo()
        estabaAbierto := 1
    Copia(CARPETA "\" EXE)
    if (A_ScriptFullPath != CARPETA "\Desinstalar.exe")
        FileCopy(A_ScriptFullPath, CARPETA "\Desinstalar.exe", 1)      ; el mismo programa sirve para desinstalar
    Acceso(ACCESO_MENU)
    if escritorio
        Acceso(ACCESO_ESCR)
    else if FileExist(ACCESO_ESCR)
        FileDelete(ACCESO_ESCR)
    ; esto es lo que la hace aparecer en Configuración > Aplicaciones
    un := '"' CARPETA '\Desinstalar.exe" /desinstalar'
    for k, v in Map("DisplayName", APP, "DisplayVersion", VERSION, "Publisher", EDITOR, "DisplayIcon", CARPETA "\" EXE
        , "InstallLocation", CARPETA, "InstallDate", FormatTime(, "yyyyMMdd"), "UninstallString", un, "QuietUninstallString", un " /silencioso")
        RegWrite(v, "REG_SZ", REG_APP, k)
    kb := (FileGetSize(CARPETA "\" EXE) + FileGetSize(CARPETA "\Desinstalar.exe")) // 1024
    for k, v in Map("EstimatedSize", kb, "NoModify", 1, "NoRepair", 1)
        RegWrite(v, "REG_DWORD", REG_APP, k)
    Asocia()
    AvisaMenu()
    if (estabaAbierto && !(silencioso && abrir))            ; en modo silencioso con /abrir ya lo abre más arriba
        try Run('"' CARPETA "\" EXE '"', CARPETA)
}
; lo suma a «Abrir con» y a Aplicaciones predeterminadas. No cambia el predeterminado: eso lo elige cada uno
Asocia() {
    ab := '"' CARPETA "\" EXE '" "%1"', ic := CARPETA "\" EXE ",0", ok := Iconos.Hace(DIRICO)
    for v in ["Audio", "Video"] {                           ; las de la primera prueba
        try RegDeleteKey(CLASES CLAVE "." v)
        for x in Iconos.tipos
            try RegDelete(CLASES "." x "\OpenWithProgids", CLAVE "." v)
    }
    RegWrite(ab, "REG_SZ", CLASES "Applications\" EXE "\shell\open\command"), RegWrite(APP, "REG_SZ", CLASES "Applications\" EXE, "FriendlyAppName"), RegWrite(ic, "REG_SZ", CLASES "Applications\" EXE "\DefaultIcon")
    RegWrite(APP, "REG_SZ", "HKCU\" CAP, "ApplicationName"), RegWrite(Tx("Música y videos", "Music and videos"), "REG_SZ", "HKCU\" CAP, "ApplicationDescription"), RegWrite(ic, "REG_SZ", "HKCU\" CAP, "ApplicationIcon")
    for x, q in Iconos.tipos {                              ; cada formato con su nombre y su ícono
        p := CLAVE "." x
        RegWrite(q[1], "REG_SZ", CLASES p), RegWrite(ok ? DIRICO "\" x ".ico" : ic, "REG_SZ", CLASES p "\DefaultIcon"), RegWrite(ab, "REG_SZ", CLASES p "\shell\open\command")
        RegWrite("", "REG_SZ", CLASES "." x "\OpenWithProgids", p), RegWrite(p, "REG_SZ", "HKCU\" CAP "\FileAssociations", "." x), RegWrite("", "REG_SZ", CLASES "Applications\" EXE "\SupportedTypes", "." x)
        if ok
            try IconoElegido("." x, DIRICO "\" x ".ico")
    }
    RegWrite(CAP, "REG_SZ", "HKCU\Software\RegisteredApplications", APP)
    DllCall("shell32\SHChangeNotify", "int", 0x08000000, "uint", 0x1000, "ptr", 0, "ptr", 0)
}
; si Windows usa una entrada propia para el programa elegido (como «mp3_auto_file»), y abre el reproductor, lleva el mismo ícono
IconoElegido(x, ico) {
    fe := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\" x
    for p in [RegRead(fe "\UserChoice", "ProgId", ""), RegRead(fe "\UserChoiceLatest\ProgId", "ProgId", "")]
        if (p != "" && InStr(p, CLAVE ".") != 1 && InStr(RegRead(CLASES p "\shell\open\command", , RegRead("HKCR\" p "\shell\open\command", , "")), "\" EXE))
            RegWrite(ico, "REG_SZ", CLASES p "\DefaultIcon")
}
; Si estaba instalado con el nombre de antes (Reproductor Moderno): se saca de «Abrir con» y de Aplicaciones,
; se cierra y se borra esa copia con sus accesos, y la biblioteca, las listas y los ajustes pasan a la carpeta nueva
QuitaNombreViejo() {
    abierta := 0
    for v in CLAVES_VIEJAS {
        cv := v[1], reg := "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\" cv
        vieja := RTrim(RegRead(reg, "InstallLocation", ""), "\"), nom := RegRead(reg, "DisplayName", v[3]), exeV := RegRead(reg, "DisplayIcon", "")
        Desasocia(cv, v[2], v[3], vieja != "" ? vieja "\iconos" : "")
        if (vieja != "" && InStr(vieja, EnvGet("LOCALAPPDATA") "\Programs\") && vieja != CARPETA) {
            if (InStr(exeV, vieja "\") = 1 && CierraApp(exeV))
                abierta := 1
            for f in [exeV, vieja "\Desinstalar.exe", A_Programs "\" nom ".lnk", A_Desktop "\" nom ".lnk"]
                if (f != "" && f != A_ScriptFullPath)
                    try FileDelete(f)
            try DirDelete(vieja)                            ; solo si quedó vacía
        }
        if InStr(RegRead(REG_INICIO, cv, ""), "\")
            try RegWrite('"' CARPETA "\" EXE '"', "REG_SZ", REG_INICIO, CLAVE), RegDelete(REG_INICIO, cv)
        try RegDeleteKey(reg)
        datosV := A_AppData "\" cv
        if (DirExist(datosV) && !DirExist(DATOS))
            try DirMove(datosV, DATOS)
    }
    return abierta
}
Desasocia(clave := CLAVE, exe := EXE, app := APP, dirico := DIRICO) {
    for x in Iconos.tipos {
        fe := "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\." x
        for p in [RegRead(fe "\UserChoice", "ProgId", ""), RegRead(fe "\UserChoiceLatest\ProgId", "ProgId", "")]
            if (p != "" && dirico != "" && InStr(RegRead(CLASES p "\DefaultIcon", , ""), dirico "\") = 1)
                try RegDeleteKey(CLASES p "\DefaultIcon")
        for p in [clave "." x, clave ".Audio", clave ".Video"]
            try RegDelete(CLASES "." x "\OpenWithProgids", p)
        try RegDeleteKey(CLASES clave "." x)
        if (dirico != "")
            try FileDelete(dirico "\" x ".ico")
    }
    for k in [CLASES "Applications\" exe, "HKCU\Software\" clave, CLASES clave ".Audio", CLASES clave ".Video"]
        try RegDeleteKey(k)
    try RegDelete("HKCU\Software\RegisteredApplications", app)
    if (dirico != "")
        try DirDelete(dirico)
    DllCall("shell32\SHChangeNotify", "int", 0x08000000, "uint", 0x1000, "ptr", 0, "ptr", 0)
}
; si el acceso directo ya está bien no lo toca: al rehacerlo, Windows lo desancla del menú Inicio
Acceso(lnk) {
    des := ""
    if FileExist(lnk)
        try FileGetShortcut(lnk, &des)
    if (des != CARPETA "\" EXE)
        FileCreateShortcut(CARPETA "\" EXE, lnk, CARPETA, , APP, CARPETA "\" EXE)
}
; si antes se instaló con otro nombre, saca lo viejo para que no quede duplicada
QuitaAnterior() {
    vieja := RTrim(RegRead(REG_APP, "InstallLocation", ""), "\")
    if (vieja = "" || vieja = CARPETA || !InStr(vieja, EnvGet("LOCALAPPDATA") "\Programs\"))
        return
    exeV := RegRead(REG_APP, "DisplayIcon", ""), nom := RegRead(REG_APP, "DisplayName", "")
    if (InStr(exeV, vieja "\") = 1)
        CierraApp(exeV)
    else
        exeV := ""
    for f in [exeV, vieja "\Desinstalar.exe", nom = "" ? "" : A_Programs "\" nom ".lnk", nom = "" ? "" : A_Desktop "\" nom ".lnk"]
        if (f != "" && f != A_ScriptFullPath)
            try FileDelete(f)
    try DirDelete(vieja)                                    ; solo si quedó vacía
    if InStr(RegRead(REG_INICIO, CLAVE, ""), vieja "\")
        RegWrite('"' CARPETA "\" EXE '"', "REG_SZ", REG_INICIO, CLAVE)
}
Copia(destino) {
    loop 10 {                                               ; el archivo puede tardar un instante en liberarse
        try {
            DirCreate(CARPETA)                              ; por si la estaba borrando una desinstalación reciente
            FileInstall("ReproductorBX.exe", destino, 1)
            return
        } catch Error as e
            Sleep(200)
    }
    throw Error(Tx("No se pudo copiar el programa. Cerrá el reproductor e intentá de nuevo", "Couldn't copy the program. Close the player and try again"))
}

; ══════════════════════════ DESINSTALAR ═══════════════════════════════
Desinstala(borraDatos) {
    CierraApp()
    ; el inicio automático solo se quita si apunta a esta instalación
    if InStr(RegRead(REG_INICIO, CLAVE, ""), CARPETA)
        RegDelete(REG_INICIO, CLAVE)
    for f in [ACCESO_MENU, ACCESO_ESCR, CARPETA "\" EXE]
        if FileExist(f)
            loop 10 {
                try {
                    FileDelete(f)
                    break
                } catch
                    Sleep(200)
            }
    if FileExist(CARPETA "\" EXE)
        throw Error(Tx("No se pudo borrar el programa. Cerrá el reproductor e intentá de nuevo", "Couldn't delete the program. Close the player and try again"))
    if borraDatos
        for f in ["config.ini", "cola.txt", "recientes.txt", "biblioteca.txt", "errores.txt", "listas\*.m3u8"]
            try FileDelete(DATOS "\" f)
    if borraDatos
        for d in ["\listas", ""]
            try DirDelete(DATOS d)
    Desasocia()
    try RegDeleteKey(REG_APP)
    AvisaMenu()
    OnExit(BorraResto)
}
BorraResto(*) {                                             ; un programa no puede borrarse a sí mismo: lo hace Windows al cerrarse
    if !FileExist(CARPETA "\Desinstalar.exe")
        return
    ; si en el medio se volvió a instalar, no toca nada
    orden := 'ping -n 3 127.0.0.1 >nul & if not exist "' CARPETA '\' EXE '" (del /q "' CARPETA '\Desinstalar.exe" & rmdir "' CARPETA '")'
    try Run(A_ComSpec ' /s /c "' orden '"', A_Temp, "Hide")
}

CierraApp(ruta := "") {                                 ; devuelve 0 si no estaba abierto, 1 si sí (así se vuelve a abrir al terminar)
    DetectHiddenWindows(false)
    if (ruta = "")
        ruta := CARPETA "\" EXE
    estaba := WinExist("ahk_exe " ruta) ? 1 : 0
    DetectHiddenWindows(true)
    for h in WinGetList("ahk_class AutoHotkey ahk_exe " ruta)
        try PostMessage(0x10, , , , h)                      ; cierre normal, así guarda los ajustes
    loop 25 {
        if !WinExist("ahk_exe " ruta)
            return estaba
        Sleep(100)
    }
    for h in WinGetList("ahk_exe " ruta)
        try ProcessClose(WinGetPID(h))
    Sleep(300)
    return estaba
}
AvisaMenu() => DllCall("shell32\SHChangeNotify", "int", 0x08000000, "uint", 0, "ptr", 0, "ptr", 0)

class Iconos {
    ; clave: [descripción que muestra el Explorador, extensiones, color, dibujo]  ·  grilla de 64×64
    ; P línea · C punto · R rectángulo · F rectángulo relleno · W línea blanca
    ; por extensión: [descripción, color, dibujo]  ·  grilla de 64×64
    ; P línea · C punto · R rectángulo · F rectángulo relleno · W línea blanca · T triángulo blanco
    static ya := 0
    static tipos => this.ya ? this.ya : this.ya := this.Arma()
    static Arma() {
        nota := "P 27.5 44 27.5 28 40.5 25 40.5 41|C 24.6 44.2 3.6|C 37.6 41.2 3.6", peli := "F 17 27 30 22 5|T 28.5 32 28.5 44 38.5 38", lis := "P 18 30 34 30|P 18 37 34 37|P 18 44 28 44|P 41 28 41 44|C 38.4 44.6 3.2|P 41 28 46 30.5"
        m := Map()
        for q in [["mp3", 0xE8590C], ["m4a", 0xD6336C], ["aac", 0xD6336C], ["flac", 0x1C7ED6], ["wav", 0x0B7285], ["wma", 0x5F3DC4], ["ogg", 0x2B8A3E], ["opus", 0x2B8A3E], ["aiff", 0x5F6B7A], ["aif", 0x5F6B7A], ["mka", 0x5F6B7A], ["ac3", 0x5F6B7A], ["amr", 0x5F6B7A]]
            m[q[1]] := [Tx("Audio ", "") StrUpper(q[1]) Tx("", " audio"), q[2], nota]
        for q in [["mp4", 0x1971C2], ["m4v", 0x1971C2], ["mkv", 0x6741D9], ["avi", 0x2F9E44], ["wmv", 0x0C8599], ["mov", 0xC2255C], ["webm", 0xE67700], ["mpg", 0x5F6B7A], ["mpeg", 0x5F6B7A], ["ts", 0x5F6B7A], ["m2ts", 0x5F6B7A], ["3gp", 0x5F6B7A], ["3g2", 0x5F6B7A], ["asf", 0x5F6B7A]]
            m[q[1]] := [Tx("Video ", "") StrUpper(q[1]) Tx("", " video"), q[2], peli]
        for x in ["m3u", "m3u8"]
            m[x] := [Tx("Lista de reproducción ", "") StrUpper(x) Tx("", " playlist"), 0x495057, lis]
        return m
    }
    static tams := [16, 20, 24, 32, 40, 48, 64, 96, 256], g := 0

    static Hace(dir) {                                      ; true si quedaron todos
        DllCall("LoadLibrary", "str", "gdiplus"), si := Buffer(24, 0), NumPut("uint", 1, si)
        if DllCall("gdiplus\GdiplusStartup", "ptr*", &tok := 0, "ptr", si, "ptr", 0)
            return false
        try {
            DirCreate(dir)
            for k, q in this.tipos
                this.Archivo(dir "\" k ".ico", q[2], q[3], StrUpper(k))
            return true
        }
        return false
    }
    static Archivo(ruta, col, dib, eti := "") {                        ; junta todos los tamaños en un .ico
        n := this.tams.Length, partes := [], tot := 6 + n * 16, tmp := A_Temp "\bmico" A_TickCount ".png"
        for t in this.tams {
            this.Dibuja(t, col, dib, tmp, eti), b := FileRead(tmp, "RAW"), partes.Push(b), tot += b.Size
        }
        try FileDelete(tmp)
        o := Buffer(tot, 0), NumPut("ushort", 0, "ushort", 1, "ushort", n, o), pos := 6 + n * 16
        for b in partes {
            e := 6 + (A_Index - 1) * 16, t := this.tams[A_Index] & 255
            NumPut("uchar", t, "uchar", t, "uchar", 0, "uchar", 0, "ushort", 1, "ushort", 32, "uint", b.Size, "uint", pos, o, e)
            DllCall("RtlMoveMemory", "ptr", o.Ptr + pos, "ptr", b, "uptr", b.Size), pos += b.Size
        }
        f := FileOpen(ruta, "w"), f.RawWrite(o), f.Close()
    }
    static Dibuja(n, col, dib, ruta, eti := "") {
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", n, "int", n, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bm := 0)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bm, "ptr*", &g := 0), this.g := g
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", g, "int", 4)
        k := n / 64, ch := n <= 24, x1 := ch ? 7 : 10, x2 := 64 - x1, y1 := ch ? 2 : 3, y2 := 64 - y1, d := ch ? 15 : 14, r := ch ? 4 : 5
        gr := Max(1, 1.5 * k) / k, x1 += gr / 2, x2 -= gr / 2, y1 += gr / 2, y2 -= gr / 2
        ; hoja con la punta doblada
        p := this.Camino([[x1, y1 + r, x1, y1, x1 + r, y1], [x2 - d, y1], [x2, y1 + d], [x2, y2 - r, x2, y2, x2 - r, y2], [x1 + r, y2, x1, y2, x1, y2 - r]], k)
        this.Rellena(p, 0xFFFFFFFF), this.Traza(p, 0xFF8A94A3, gr * k), DllCall("gdiplus\GdipDeletePath", "ptr", p)
        p := this.Camino([[x2 - d, y1], [x2, y1 + d], [x2 - d + r * 0.7, y1 + d, x2 - d, y1 + d, x2 - d, y1 + d - r * 0.7]], k)
        this.Rellena(p, 0xFFDDE2E9), this.Traza(p, 0xFF8A94A3, gr * k), DllCall("gdiplus\GdipDeletePath", "ptr", p)
        con := eti != "" && n >= 32                         ; en los grandes, abajo va el formato (MP3, FLAC…)
        z := ch ? 1.22 : con ? 0.84 : 1.06, X := (v) => (32 + (v - 32) * z) * k, Y := (v) => ((ch ? 39 : con ? 31 : 37.5) + (v - 38) * z) * k
        w := Max(n <= 20 ? 1.35 : 1.6, (ch ? 4.2 : 3.4) * k), c := 0xFF000000 | col
        loop parse dib, "|" {
            q := StrSplit(A_LoopField, " ")
            switch q[1] {
                case "P", "W":
                    m := (q.Length - 1) // 2, b := Buffer(m * 8)
                    loop m
                        NumPut("float", X(q[A_Index * 2]), "float", Y(q[A_Index * 2 + 1]), b, (A_Index - 1) * 8)
                    pl := this.Lapiz(q[1] = "W" ? 0xFFFFFFFF : c, w), DllCall("gdiplus\GdipDrawLines", "ptr", g, "ptr", pl, "ptr", b, "int", m), DllCall("gdiplus\GdipDeletePen", "ptr", pl)
                case "C":
                    a := Max(q[4] * z * k, w * 0.85), DllCall("gdiplus\GdipCreateSolidFill", "uint", c, "ptr*", &br := 0)
                    DllCall("gdiplus\GdipFillEllipse", "ptr", g, "ptr", br, "float", X(q[2]) - a, "float", Y(q[3]) - a, "float", a * 2, "float", a * 2), DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
                case "T":
                    tb := Buffer(24)
                    loop 3
                        NumPut("float", X(q[A_Index * 2]), "float", Y(q[A_Index * 2 + 1]), tb, (A_Index - 1) * 8)
                    DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFFFFFFF, "ptr*", &br := 0), DllCall("gdiplus\GdipFillPolygon", "ptr", g, "ptr", br, "ptr", tb, "int", 3, "int", 0), DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
                case "R", "F":
                    a := q[2], b := q[3], e := a + q[4], f := b + q[5], s := q[6]
                    p := this.Camino([[a, b + s, a, b, a + s, b], [e - s, b, e, b, e, b + s], [e, f - s, e, f, e - s, f], [a + s, f, a, f, a, f - s]], 1, X, Y)
                    (q[1] = "F") ? this.Rellena(p, c) : this.Traza(p, c, w), DllCall("gdiplus\GdipDeletePath", "ptr", p)
            }
        }
        if con {                                            ; la banda con el nombre del formato
            p := this.Camino([[16, 45.5 + 3, 16, 45.5, 16 + 3, 45.5], [48 - 3, 45.5, 48, 45.5, 48, 45.5 + 3], [48, 56 - 3, 48, 56, 48 - 3, 56], [16 + 3, 56, 16, 56, 16, 56 - 3]], k)
            this.Rellena(p, c), DllCall("gdiplus\GdipDeletePath", "ptr", p)
            DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI", "ptr", 0, "ptr*", &fam := 0)
            if !fam
                DllCall("gdiplus\GdipGetGenericFontFamilySansSerif", "ptr*", &fam := 0)
            DllCall("gdiplus\GdipCreateFont", "ptr", fam, "float", (StrLen(eti) > 3 ? 7.4 : 8.4) * k, "int", 1, "int", 2, "ptr*", &fo := 0)
            DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000, "int", 0, "ptr*", &sf := 0), DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", sf, "int", 1), DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", sf, "int", 1)
            DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 4), rf := Buffer(16), NumPut("float", 14 * k, "float", 45 * k, "float", 36 * k, "float", 11.5 * k, rf)
            DllCall("gdiplus\GdipCreateSolidFill", "uint", 0xFFFFFFFF, "ptr*", &br := 0), DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", eti, "int", -1, "ptr", fo, "ptr", rf, "ptr", sf, "ptr", br)
            DllCall("gdiplus\GdipDeleteBrush", "ptr", br), DllCall("gdiplus\GdipDeleteStringFormat", "ptr", sf), DllCall("gdiplus\GdipDeleteFont", "ptr", fo), DllCall("gdiplus\GdipDeleteFontFamily", "ptr", fam)
        }
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", g), id := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", id)      ; PNG
        s := DllCall("gdiplus\GdipSaveImageToFile", "ptr", bm, "wstr", ruta, "ptr", id, "ptr", 0), DllCall("gdiplus\GdipDisposeImage", "ptr", bm)
        if s
            throw Error("ícono")
    }
    ; figura cerrada: [x, y] es una punta, [x, y, esquina, x, y] una esquina redondeada
    static Camino(L, k, X := 0, Y := 0) {
        DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &p := 0), X := X ? X : (v) => v * k, Y := Y ? Y : (v) => v * k, u := 0
        for q in L.Clone() {
            if u
                DllCall("gdiplus\GdipAddPathLine", "ptr", p, "float", X(u[1]), "float", Y(u[2]), "float", X(q[1]), "float", Y(q[2]))
            if (q.Length = 6) {
                f := 0.55, DllCall("gdiplus\GdipAddPathBezier", "ptr", p, "float", X(q[1]), "float", Y(q[2]), "float", X(q[1] + (q[3] - q[1]) * f), "float", Y(q[2] + (q[4] - q[2]) * f)
                    , "float", X(q[5] + (q[3] - q[5]) * f), "float", Y(q[6] + (q[4] - q[6]) * f), "float", X(q[5]), "float", Y(q[6])), u := [q[5], q[6]]
            } else
                u := q
        }
        DllCall("gdiplus\GdipClosePathFigure", "ptr", p)
        return p
    }
    static Rellena(p, c) {
        DllCall("gdiplus\GdipCreateSolidFill", "uint", c, "ptr*", &b := 0), DllCall("gdiplus\GdipFillPath", "ptr", this.g, "ptr", b, "ptr", p), DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
    }
    static Traza(p, c, w) {
        l := this.Lapiz(c, w), DllCall("gdiplus\GdipDrawPath", "ptr", this.g, "ptr", l, "ptr", p), DllCall("gdiplus\GdipDeletePen", "ptr", l)
    }
    static Lapiz(c, w) {
        DllCall("gdiplus\GdipCreatePen1", "uint", c, "float", w, "int", 2, "ptr*", &l := 0), DllCall("gdiplus\GdipSetPenLineCap197819", "ptr", l, "int", 2, "int", 2, "int", 0), DllCall("gdiplus\GdipSetPenLineJoin", "ptr", l, "int", 2)
        return l
    }
}

; ══════════════════════════ VENTANA ═══════════════════════════════════
class Ventana {
    static Abre(quitar) {
        this.anterior := RegRead(REG_APP, "DisplayVersion", "")
        this.quitar := quitar
        g := this.g := Gui("-MinimizeBox -MaximizeBox", quitar ? Tx("Desinstalar ", "Uninstall ") APP : Tx("Instalar ", "Install ") APP)
        g.BackColor := "202020", g.MarginX := 0, g.MarginY := 0
        for q in [[20, 1], [33, 2], [35, 0x202020]]         ; barra oscura, esquinas redondeadas, mismo color
            try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", g.Hwnd, "int", q[1], "int*", q[2], "int", 4)
        try {
            if A_IsCompiled
                g.Add("Picture", "x28 y26 w64 h64 Icon1", A_ScriptFullPath)
            else
                g.Add("Picture", "x28 y26 w64 h64", "ReproductorBX.ico")
        }
        this.tit := this.Texto(APP, 110, 28, 330, 32, 17, "FFFFFF", "Segoe UI Semibold")
        this.sub := this.Texto("", 110, 62, 330, 24, 10, "B8B8B8")
        this.men := this.Texto("", 28, 112, 412, 44, 10, "D8D8D8")
        this.c1 := this.Casilla(162)
        this.barra := g.Add("Progress", "x28 y176 w412 h6 Background3A3A3A c60CDFF Hidden")
        this.av := this.Texto(AVISO, 28, 196, 412, 64, 9, "A8A8A8")
        this.pv := this.Texto(Tx("Política de privacidad", "Privacy policy"), 28, 262, 200, 20, 9, "60CDFF")
        this.pv.OnEvent("Click", (*) => Run(PRIVACIDAD))
        this.sec := this.Boton(208, "2D2D2D", "FFFFFF"), this.pri := this.Boton(328, "60CDFF", "101010")
        g.Add("Button", "x-90 y0 w20 h20 Default", "").OnEvent("Click", (*) => this.pri.v.Call())
        g.OnEvent("Close", (*) => ExitApp()), g.OnEvent("Escape", (*) => ExitApp())
        if quitar
            this.PantQuitar()
        else
            this.PantInicio()
        g.Show("w468 h352")
    }
    static Texto(t, x, y, w, h, tam, col, f := "Segoe UI") {
        this.g.SetFont("s" tam " c" col " norm", f)
        return this.g.Add("Text", Format("x{} y{} w{} h{} BackgroundTrans", x, y, w, h), t)
    }
    static Casilla(y) {
        c := this.g.Add("CheckBox", "x28 y" y " w20 h22 Hidden")
        try DllCall("uxtheme\SetWindowTheme", "ptr", c.Hwnd, "str", "DarkMode_Explorer", "ptr", 0)
        t := this.Texto("", 52, y + 1, 390, 22, 10, "E8E8E8")
        t.OnEvent("Click", (*) => c.Value := !c.Value), t.OnEvent("DoubleClick", (*) => c.Value := !c.Value)
        return {c: c, t: t}
    }
    static Pon(q, t, v) {
        q.c.Visible := q.t.Visible := t != "", q.t.Value := t, q.c.Value := v
    }
    static Boton(x, fondo, col) {
        o := {v: (*) => 0, fondo: fondo, col: col, b: this.g.Add("Picture", "x" x " y294 w112 h34 Hidden Background202020")}
        o.b.OnEvent("Click", (*) => o.v.Call()), o.b.OnEvent("DoubleClick", (*) => o.v.Call())
        return o
    }
    static PonB(o, t, fn) {
        o.v := fn
        if (t != "")
            o.b.Value := "HBITMAP:" this.DibujaB(t, o.fondo, o.col)
        o.b.Visible := t != ""
        WinRedraw(this.g.Hwnd)
    }
    ; dibuja el botón redondeado con GDI+ al tamaño exacto de la pantalla
    static DibujaB(t, fondo, col) {
        static tok := 0
        if !tok {
            DllCall("LoadLibrary", "str", "gdiplus"), si := Buffer(24, 0), NumPut("uint", 1, si)
            DllCall("gdiplus\GdiplusStartup", "ptr*", &tok, "ptr", si, "ptr", 0)
        }
        e := A_ScreenDPI / 96, w := Round(112 * e), h := Round(34 * e), d := 12 * e
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &bm := 0)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bm, "ptr*", &gr := 0)
        DllCall("gdiplus\GdipSetSmoothingMode", "ptr", gr, "int", 4), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", gr, "int", 4), DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", gr, "int", 4)
        DllCall("gdiplus\GdipGraphicsClear", "ptr", gr, "uint", 0xFF202020)
        DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &ca := 0)
        for q in [[0, 0, 180], [w - d, 0, 270], [w - d, h - d, 0], [0, h - d, 90]]
            DllCall("gdiplus\GdipAddPathArc", "ptr", ca, "float", q[1], "float", q[2], "float", d, "float", d, "float", q[3], "float", 90)
        DllCall("gdiplus\GdipClosePathFigure", "ptr", ca)
        DllCall("gdiplus\GdipCreateSolidFill", "uint", Integer("0xFF" fondo), "ptr*", &b1 := 0), DllCall("gdiplus\GdipCreateSolidFill", "uint", Integer("0xFF" col), "ptr*", &b2 := 0)
        DllCall("gdiplus\GdipFillPath", "ptr", gr, "ptr", b1, "ptr", ca)
        fa := 0, est := 0
        if DllCall("gdiplus\GdipCreateFontFamilyFromName", "str", "Segoe UI Semibold", "ptr", 0, "ptr*", &fa)
            est := 1, DllCall("gdiplus\GdipGetGenericFontFamilySansSerif", "ptr*", &fa)
        DllCall("gdiplus\GdipCreateFont", "ptr", fa, "float", 13.5 * e, "int", est, "int", 2, "ptr*", &fu := 0)
        DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000, "int", 0, "ptr*", &fo := 0)
        DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fo, "int", 1), DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fo, "int", 1)
        rc := Buffer(16), NumPut("float", 0, "float", -e / 2, "float", w, "float", h, rc)
        DllCall("gdiplus\GdipDrawString", "ptr", gr, "str", t, "int", -1, "ptr", fu, "ptr", rc, "ptr", fo, "ptr", b2)
        DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", bm, "ptr*", &hb := 0, "uint", 0xFF202020)
        DllCall("gdiplus\GdipDeleteFont", "ptr", fu), DllCall("gdiplus\GdipDeleteFontFamily", "ptr", fa), DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fo)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", b1), DllCall("gdiplus\GdipDeleteBrush", "ptr", b2), DllCall("gdiplus\GdipDeletePath", "ptr", ca)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", gr), DllCall("gdiplus\GdipDisposeImage", "ptr", bm)
        return hb
    }
    static PantInicio() {
        this.av.Visible := this.pv.Visible := true
        a := this.anterior, n := a = "" ? 0 : VerCompare(VERSION, a)
        this.sub.Value := Tx("Versión ", "Version ") VERSION (a != "" && n ? Tx("   ·   instalada: ", "   ·   installed: ") a : "")
        this.men.Value := a = "" ? Tx("Se instala solo para tu usuario y no necesita permisos de administrador.", "It installs only for your user and doesn't need administrator rights.")
            : n > 0 ? Tx("Se va a actualizar. Tu biblioteca, tus listas y tus ajustes se conservan.", "It will be updated. Your library, playlists and settings are kept.")
            : n = 0 ? Tx("Esta versión ya está instalada. Podés volver a instalarla o quitarla.", "This version is already installed. You can reinstall or remove it.")
            : Tx("Tenés instalada una versión más nueva que esta.", "You have a newer version installed than this one.")
        this.Pon(this.c1, Tx("Crear un acceso directo en el escritorio", "Create a desktop shortcut"), a = "" || FileExist(ACCESO_ESCR) != "")
        this.PonB(this.pri, a = "" ? Tx("Instalar", "Install") : n > 0 ? Tx("Actualizar", "Update") : n = 0 ? Tx("Reinstalar", "Reinstall") : Tx("Instalar igual", "Install anyway"), (*) => this.Hace())
        if (a = "")
            this.PonB(this.sec, Tx("Cancelar", "Cancel"), (*) => ExitApp())
        else
            this.PonB(this.sec, Tx("Desinstalar", "Uninstall"), (*) => (this.quitar := true, this.PantQuitar()))
    }
    static PantQuitar() {
        this.av.Visible := this.pv.Visible := false
        this.sub.Value := Tx("Desinstalar", "Uninstall")
        this.men.Value := Tx("Se van a quitar el programa y sus accesos directos. Tu música y tus videos no se borran.", "The program and its shortcuts will be removed. Your music and videos are not deleted.")
        this.Pon(this.c1, Tx("Borrar también mis ajustes y mis listas", "Also delete my settings and playlists"), 0)
        this.PonB(this.pri, Tx("Desinstalar", "Uninstall"), (*) => this.Hace()), this.PonB(this.sec, Tx("Cancelar", "Cancel"), (*) => ExitApp())
    }
    static AbreApp() {
        static abriendo := false
        if abriendo                                         ; evita abrirla dos veces con un doble clic
            return
        abriendo := true
        try Run('"' CARPETA "\" EXE '"', CARPETA, , &pid)
        catch {
            abriendo := false, this.men.Value := Tx("No se pudo abrir. Probá desde el menú Inicio.", "Couldn't open it. Try from the Start menu.")
            return
        }
        ; el instalador le cede el foco y recién se cierra cuando el reproductor ya está adelante
        DllCall("AllowSetForegroundWindow", "uint", pid)
        DetectHiddenWindows(false)
        if (h := WinWait("ahk_pid " pid, , 8)) {
            WinActivate(h)
            WinWaitActive(h, , 2)
        }
        ExitApp()
    }
    static Hace() {
        this.av.Visible := this.pv.Visible := false
        q := this.quitar, op1 := this.c1.c.Value
        this.Pon(this.c1, "", 0), this.PonB(this.pri, "", (*) => 0), this.PonB(this.sec, "", (*) => 0)
        this.men.Value := q ? Tx("Desinstalando…", "Uninstalling…") : Tx("Instalando…", "Installing…"), this.barra.Value := 15, this.barra.Visible := true
        Sleep(150)
        try {
            if q
                Desinstala(op1)
            else
                Instala(op1)
        } catch Error as e {
            this.barra.Visible := false, this.men.Value := e.Message
            this.PonB(this.pri, Tx("Reintentar", "Try again"), (*) => this.Hace()), this.PonB(this.sec, Tx("Cerrar", "Close"), (*) => ExitApp())
            this.c1.c.Value := op1
            return
        }
        loop 17
            this.barra.Value := 15 + A_Index * 5, Sleep(15)
        this.barra.Visible := false
        if q
            this.sub.Value := Tx("Desinstalado", "Uninstalled"), this.men.Value := Tx("Listo, se quitó de tu equipo.", "Done, it was removed from your computer.") (op1 ? "" : Tx(" Tus listas y tus ajustes quedaron guardados.", " Your playlists and settings were kept."))
        else {
            this.sub.Value := Tx("Versión ", "Version ") VERSION, this.men.Value := Tx("Listo. Lo encontrás en el menú Inicio como «", "Done. You'll find it in the Start menu as “") APP Tx("».", "”.")
            this.PonB(this.sec, Tx("Cerrar", "Close"), (*) => ExitApp()), this.PonB(this.pri, Tx("Abrir", "Open"), (*) => this.AbreApp())
            return
        }
        this.PonB(this.pri, Tx("Cerrar", "Close"), (*) => ExitApp())
    }
}
