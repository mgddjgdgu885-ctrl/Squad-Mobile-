class_name Loc

# Arabic shaping / RTL is handled by Godot's text server automatically.
const CODES := ["ar", "en", "fr", "es", "tr", "ru", "de", "id"]
const NAMES := ["العربية", "English", "Français", "Español", "Türkçe", "Русский", "Deutsch", "Bahasa Indonesia"]
static var idx := 0

const RAW := {
	"play_online": "العب أونلاين|PLAY ONLINE|JOUER EN LIGNE|JUGAR ONLINE|ONLINE OYNA|ИГРАТЬ ОНЛАЙН|ONLINE SPIELEN|MAIN ONLINE",
	"play_offline": "العب بدون إنترنت|PLAY OFFLINE|JOUER HORS LIGNE|JUGAR OFFLINE|ÇEVRİMDIŞI OYNA|ИГРАТЬ ОФФЛАЙН|OFFLINE SPIELEN|MAIN OFFLINE",
	"store": "المتجر|STORE|BOUTIQUE|TIENDA|MAĞAZA|МАГАЗИН|SHOP|TOKO",
	"market": "السوق|MARKET|MARCHÉ|MERCADO|PAZAR|РЫНОК|MARKTPLATZ|PASAR",
	"inventory": "المخزون|INVENTORY|INVENTAIRE|INVENTARIO|ENVANTER|ИНВЕНТАРЬ|INVENTAR|INVENTARIS",
	"garage": "الكراج|GARAGE|GARAGE|GARAJE|GARAJ|ГАРАЖ|GARAGE|GARASI",
	"customize": "تخصيص الجندي|SOLDIER CUSTOMIZATION|PERSONNALISATION|PERSONALIZAR SOLDADO|ASKER ÖZELLEŞTİRME|НАСТРОЙКА БОЙЦА|SOLDAT ANPASSEN|KUSTOMISASI PRAJURIT",
	"settings": "الإعدادات|SETTINGS|PARAMÈTRES|AJUSTES|AYARLAR|НАСТРОЙКИ|EINSTELLUNGEN|PENGATURAN",
	"soon": "قريباً|COMING SOON|BIENTÔT|PRÓXIMAMENTE|YAKINDA|СКОРО|DEMNÄCHST|SEGERA",
	"online_na": "الأونلاين غير جاهز بعد: يحتاج سيرفر حقيقي|Online needs a real server - not built yet|En ligne : serveur requis, pas encore prêt|Online requiere servidor real - aún no disponible|Online gerçek sunucu gerektirir - henüz hazır değil|Онлайн требует сервер - пока не готово|Online braucht einen Server - noch nicht fertig|Online butuh server asli - belum siap",
	"language": "اللغة|LANGUAGE|LANGUE|IDIOMA|DİL|ЯЗЫК|SPRACHE|BAHASA",
	"graphics": "الجرافيك|GRAPHICS|GRAPHISMES|GRÁFICOS|GRAFİK|ГРАФИКА|GRAFIK|GRAFIK",
	"back": "رجوع|BACK|RETOUR|ATRÁS|GERİ|НАЗАД|ZURÜCK|KEMBALI",
	"loading": "جاري تحميل الخريطة|LOADING MAP|CHARGEMENT|CARGANDO|YÜKLENİYOR|ЗАГРУЗКА|LADEN|MEMUAT",
	"died": "لقد قُتلت|YOU DIED|VOUS ÊTES MORT|HAS MUERTO|ÖLDÜN|ВЫ ПОГИБЛИ|DU BIST TOT|ANDA TEWAS",
	"respawn": "العودة للمعركة|RESPAWN|RÉAPPARAÎTRE|REAPARECER|YENİDEN DOĞ|ВОЗРОЖДЕНИЕ|WIEDERBELEBEN|MUNCUL LAGI",
	"kills": "القتلى|KILLS|ÉLIMINATIONS|BAJAS|ÖLDÜRME|УБИЙСТВА|ABSCHÜSSE|KILL",
	"difficulty": "الصعوبة|DIFFICULTY|DIFFICULTÉ|DIFICULTAD|ZORLUK|СЛОЖНОСТЬ|SCHWIERIGKEIT|KESULITAN",
	"easy": "سهل|EASY|FACILE|FÁCIL|KOLAY|ЛЕГКО|LEICHT|MUDAH",
	"normal": "عادي|NORMAL|NORMAL|NORMAL|NORMAL|НОРМАЛЬНО|NORMAL|NORMAL",
	"hard": "صعب|HARD|DIFFICILE|DIFÍCIL|ZOR|СЛОЖНО|SCHWER|SULIT",
	"start": "ابدأ المعركة|START|COMMENCER|INICIAR|BAŞLAT|НАЧАТЬ|START|MULAI",
	"menu": "القائمة|MENU|MENU|MENÚ|MENÜ|МЕНЮ|MENÜ|MENU",
	"reload": "تلقيم|RELOAD|RECHARGER|RECARGAR|ŞARJÖR|ПЕРЕЗАРЯДКА|NACHLADEN|ISI ULANG",
	"fire": "نار|FIRE|TIR|FUEGO|ATEŞ|ОГОНЬ|FEUER|TEMBAK",
	"aim": "تصويب|AIM|VISER|APUNTAR|NİŞAN|ПРИЦЕЛ|ZIELEN|BIDIK",
	"jump": "قفز|JUMP|SAUT|SALTO|ZIPLA|ПРЫЖОК|SPRUNG|LONCAT",
	"crouch": "انحناء|CROUCH|ACCROUPI|AGACHAR|EĞİL|ПРИСЕСТЬ|DUCKEN|JONGKOK",
	"swap": "تبديل|SWAP|CHANGER|CAMBIAR|DEĞİŞ|СМЕНА|WECHSEL|GANTI",
	"victory": "النصر|VICTORY|VICTOIRE|VICTORIA|ZAFER|ПОБЕДА|SIEG|MENANG",
	"defeat": "الهزيمة|DEFEAT|DÉFAITE|DERROTA|YENİLGİ|ПОРАЖЕНИЕ|NIEDERLAGE|KALAH",
	"reward": "المكافأة|REWARD|RÉCOMPENSE|RECOMPENSA|ÖDÜL|НАГРАДА|BELOHNUNG|HADIAH",
	"coins": "العملات|COINS|PIÈCES|MONEDAS|PARA|МОНЕТЫ|MÜNZEN|KOIN",
	"map_city": "المدينة الكبرى|GRAND CITY|GRANDE VILLE|GRAN CIUDAD|BÜYÜK ŞEHİR|БОЛЬШОЙ ГОРОД|GROSSSTADT|KOTA BESAR",
	"exit": "خروج|EXIT|QUITTER|SALIR|ÇIKIŞ|ВЫХОД|BEENDEN|KELUAR",
	"character": "اختيار الشخصية|CHARACTER|PERSONNAGE|PERSONAJE|KARAKTER|ПЕРСОНАЖ|CHARAKTER|KARAKTER",
	"play": "اللعب|PLAY|JOUER|JUGAR|OYNA|ИГРАТЬ|SPIELEN|MAIN",
	"pause": "إيقاف مؤقت|PAUSED|PAUSE|PAUSA|DURAKLATILDI|ПАУЗА|PAUSE|JEDA",
	"resume": "متابعة|RESUME|REPRENDRE|CONTINUAR|DEVAM|ПРОДОЛЖИТЬ|WEITER|LANJUT",
	"restart": "إعادة المباراة|RESTART|REJOUER|REINICIAR|YENİDEN|ЗАНОВО|NEUSTART|ULANG",
	"i_open": "فتح|OPEN|OUVRIR|ABRIR|AÇ|ОТКРЫТЬ|ÖFFNEN|BUKA",
	"i_close": "إغلاق|CLOSE|FERMER|CERRAR|KAPAT|ЗАКРЫТЬ|SCHLIESSEN|TUTUP",
	"i_pick": "جمع|PICK UP|RAMASSER|RECOGER|AL|ВЗЯТЬ|AUFNEHMEN|AMBIL",
	"i_use": "استخدام|USE|UTILISER|USAR|KULLAN|ИСПОЛЬЗОВАТЬ|BENUTZEN|PAKAI",
	"buy": "شراء|BUY|ACHETER|COMPRAR|SATIN AL|КУПИТЬ|KAUFEN|BELI",
	"owned": "مملوك|OWNED|POSSÉDÉ|COMPRADO|SAHİP|ЕСТЬ|BESITZ|DIMILIKI",
	"equip": "تجهيز|EQUIP|ÉQUIPER|EQUIPAR|KUŞAN|ВЗЯТЬ|AUSRÜSTEN|PAKAI",
	"equipped": "مجهّز|EQUIPPED|ÉQUIPÉ|EQUIPADO|KUŞANILDI|ВЫБРАНО|AUSGERÜSTET|DIPAKAI",
	"no_coins": "عملاتك لا تكفي|NOT ENOUGH COINS|PAS ASSEZ DE PIÈCES|MONEDAS INSUFICIENTES|YETERSİZ PARA|НЕ ХВАТАЕТ МОНЕТ|ZU WENIG MÜNZEN|KOIN KURANG",
	"sens": "حساسية الكاميرا|CAMERA SENSITIVITY|SENSIBILITÉ|SENSIBILIDAD|HASSASİYET|ЧУВСТВИТЕЛЬНОСТЬ|EMPFINDLICHKEIT|SENSITIVITAS",
	"recoil": "قوة الارتداد|RECOIL|RECUL|RETROCESO|GERİ TEPME|ОТДАЧА|RÜCKSTOSS|RECOIL",
	"ui_size": "حجم الأزرار|BUTTON SIZE|TAILLE BOUTONS|TAMAÑO BOTONES|DÜĞME BOYUTU|РАЗМЕР КНОПОК|TASTENGRÖSSE|UKURAN TOMBOL",
	"ui_alpha": "شفافية الأزرار|BUTTON OPACITY|OPACITÉ|OPACIDAD|OPAKLIK|ПРОЗРАЧНОСТЬ|DECKKRAFT|OPASITAS",
	"volume": "مستوى الصوت|VOLUME|VOLUME|VOLUMEN|SES|ГРОМКОСТЬ|LAUTSTÄRKE|VOLUME",
	"loadout": "السلاح الابتدائي|STARTING WEAPON|ARME DE DÉPART|ARMA INICIAL|BAŞLANGIÇ SİLAHI|СТАРТОВОЕ ОРУЖИЕ|STARTWAFFE|SENJATA AWAL",
	"auto": "تلقائي|AUTO|AUTO|AUTO|OTO|АВТО|AUTO|OTO",
}

static func default_lang() -> int:
	var l: String = OS.get_locale_language()
	var i: int = CODES.find(l)
	return i if i >= 0 else 0

static func t(key: String) -> String:
	var s: String = RAW.get(key, key)
	var p: PackedStringArray = s.split("|")
	if idx < p.size():
		return p[idx]
	return p[0]
