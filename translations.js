(() => {
  const defaultLanguage = 'en';
  const supportedLanguages = ['en', 'pt-BR', 'es', 'de', 'it'];

  const translations = {
    en: {
      badge: 'In development · for iPad',
      heroDescription: 'Vocalis is a communication aid for iPad, in development, for people who find speaking difficult.',
      statusNote: 'Not yet available: there is no public release or test build.',
      followLink: 'Follow progress on GitHub',
      heroImageAlt: 'Illustration of a tablet showing a text field, large phrase buttons and a speaker symbol',
      nowHeading: 'In the development build today',
      nowIntro: 'These parts exist in the current code. They have not yet been tested on a physical iPad.',
      phrasesTitle: 'Phrase bank',
      phrasesText: 'Starter phrases in English and Brazilian Portuguese. Add, edit, delete and mark favorites.',
      speakTitle: 'Speak aloud',
      speakText: 'Phrases are spoken with the voices installed on the iPad.',
      historyTitle: 'History',
      historyText: 'Spoken phrases are listed on the device. Delete single entries or clear them all.',
      missingHeading: 'Not working yet',
      missingAi: 'AI sentence suggestions: no AI model is included yet.',
      missingSpeech: 'Speech input: text has to be typed.',
      missingSettings: 'Settings and personalization screens.',
      missingUrgent: 'A shortcut to urgent phrases.',
      missingAccess: 'Manual VoiceOver and Switch Control checks.',
      plannedHeading: 'What we are working toward',
      plannedText: 'On-device suggestions that turn a short typed fragment such as “want water” into a full sentence, which you check before it is spoken. This is a goal, not a current feature.',
      plannedStyle: 'Planned: your preferred tone and vocabulary.',
      plannedSpeech: 'Planned: speaking in fragments instead of typing.',
      plannedExplore: 'Being explored: symbols and eye tracking.',
      medicalHeading: 'Not a medical device',
      medicalText: 'Vocalis does not diagnose, treat or replace clinical care. Do not rely on it to reach emergency help.',
      privacyHeading: 'Privacy',
      privacyApp: 'The current app code contains no networking, analytics or accounts. Its data stays on the iPad and in that iPad’s own backups.',
      privacySite: 'This page has no cookies, analytics or forms. It saves your language and theme choice in your browser. It is hosted on GitHub Pages, and GitHub may log visitor IP addresses.',
      supportHeading: 'Support the project',
      supportText: 'You can support development with a donation through PayPal. Questions and feedback go to the public GitHub issues page, so do not include personal or health information.',
      fundingPayPalButton: 'Donate with PayPal',
      contactLink: 'Open an issue on GitHub',
      footerRights: 'All rights reserved.',
      languageLabel: 'Language',
      themeToggleLight: 'Switch to Dark Mode',
      themeToggleDark: 'Switch to Light Mode'
    },
    'pt-BR': {
      badge: 'Em desenvolvimento · para iPad',
      heroDescription: 'O Vocalis é um recurso de comunicação para iPad, em desenvolvimento, para pessoas com dificuldade para falar.',
      statusNote: 'Ainda não disponível: não há versão pública nem de teste.',
      followLink: 'Acompanhe o progresso no GitHub',
      heroImageAlt: 'Ilustração de um tablet com um campo de texto, botões grandes de frases e um símbolo de alto-falante',
      nowHeading: 'Na versão em desenvolvimento hoje',
      nowIntro: 'Estas partes existem no código atual. Ainda não foram testadas em um iPad físico.',
      phrasesTitle: 'Banco de frases',
      phrasesText: 'Frases iniciais em inglês e português do Brasil. Adicione, edite, exclua e marque favoritas.',
      speakTitle: 'Falar em voz alta',
      speakText: 'As frases são faladas com as vozes instaladas no iPad.',
      historyTitle: 'Histórico',
      historyText: 'As frases faladas ficam listadas no aparelho. Exclua itens individuais ou apague todos.',
      missingHeading: 'O que ainda não funciona',
      missingAi: 'Sugestões de frases por IA: nenhum modelo de IA está incluído ainda.',
      missingSpeech: 'Entrada por voz: é preciso digitar o texto.',
      missingSettings: 'Telas de ajustes e personalização.',
      missingUrgent: 'Um atalho para frases urgentes.',
      missingAccess: 'Verificações manuais com VoiceOver e Controle Assistivo.',
      plannedHeading: 'Onde queremos chegar',
      plannedText: 'Sugestões feitas no próprio aparelho que transformam um fragmento digitado, como “querer água”, em uma frase completa, que você confere antes de ser falada. É uma meta, não um recurso atual.',
      plannedStyle: 'Planejado: seu tom e vocabulário preferidos.',
      plannedSpeech: 'Planejado: falar em fragmentos em vez de digitar.',
      plannedExplore: 'Em estudo: símbolos e rastreamento ocular.',
      medicalHeading: 'Não é um dispositivo médico',
      medicalText: 'O Vocalis não diagnostica, não trata e não substitui o cuidado clínico. Não dependa dele para pedir socorro em uma emergência.',
      privacyHeading: 'Privacidade',
      privacyApp: 'O código atual do aplicativo não tem rede, análise de uso nem contas. Os dados ficam no iPad e nos backups do próprio iPad.',
      privacySite: 'Esta página não usa cookies, análise de uso nem formulários. Ela salva no seu navegador o idioma e o tema escolhidos. Está hospedada no GitHub Pages, e o GitHub pode registrar o endereço IP dos visitantes.',
      supportHeading: 'Apoie o projeto',
      supportText: 'Você pode apoiar o desenvolvimento com uma doação pelo PayPal. Perguntas e sugestões vão para a página pública de issues do GitHub; não inclua dados pessoais ou de saúde.',
      fundingPayPalButton: 'Doar com PayPal',
      contactLink: 'Abrir uma issue no GitHub',
      footerRights: 'Todos os direitos reservados.',
      languageLabel: 'Idioma',
      themeToggleLight: 'Mudar para modo escuro',
      themeToggleDark: 'Mudar para modo claro'
    },
    es: {
      badge: 'En desarrollo · para iPad',
      heroDescription: 'Vocalis es una ayuda de comunicación para iPad, en desarrollo, para personas con dificultades para hablar.',
      statusNote: 'Todavía no está disponible: no hay versión pública ni de prueba.',
      followLink: 'Sigue el progreso en GitHub',
      heroImageAlt: 'Ilustración de una tableta con un campo de texto, botones grandes de frases y un símbolo de altavoz',
      nowHeading: 'En la versión en desarrollo hoy',
      nowIntro: 'Estas partes existen en el código actual. Todavía no se han probado en un iPad físico.',
      phrasesTitle: 'Banco de frases',
      phrasesText: 'Frases iniciales en inglés y portugués de Brasil. Añade, edita, elimina y marca favoritas.',
      speakTitle: 'Hablar en voz alta',
      speakText: 'Las frases se pronuncian con las voces instaladas en el iPad.',
      historyTitle: 'Historial',
      historyText: 'Las frases pronunciadas se listan en el dispositivo. Borra entradas sueltas o todas.',
      missingHeading: 'Lo que todavía no funciona',
      missingAi: 'Sugerencias de frases con IA: aún no se incluye ningún modelo de IA.',
      missingSpeech: 'Entrada por voz: hay que escribir el texto.',
      missingSettings: 'Pantallas de ajustes y personalización.',
      missingUrgent: 'Un acceso rápido a frases urgentes.',
      missingAccess: 'Comprobaciones manuales con VoiceOver y Control por botón.',
      plannedHeading: 'Hacia dónde vamos',
      plannedText: 'Sugerencias en el propio dispositivo que conviertan un fragmento escrito, como “quiero agua”, en una frase completa que revisas antes de que se pronuncie. Es un objetivo, no una función actual. La aplicación está disponible en inglés y portugués de Brasil.',
      plannedStyle: 'Previsto: su tono y vocabulario preferidos.',
      plannedSpeech: 'Previsto: hablar con fragmentos en lugar de escribir.',
      plannedExplore: 'En estudio: símbolos y seguimiento ocular.',
      medicalHeading: 'No es un producto sanitario',
      medicalText: 'Vocalis no diagnostica, no trata ni sustituye la atención clínica. No dependas de él para pedir ayuda en una emergencia.',
      privacyHeading: 'Privacidad',
      privacyApp: 'El código actual de la aplicación no tiene red, analítica ni cuentas. Los datos se quedan en el iPad y en las copias de seguridad del propio iPad.',
      privacySite: 'Esta página no usa cookies, analítica ni formularios. Guarda en tu navegador el idioma y el tema elegidos. Está alojada en GitHub Pages, y GitHub puede registrar las direcciones IP de los visitantes.',
      supportHeading: 'Apoya el proyecto',
      supportText: 'Puedes apoyar el desarrollo con un donativo por PayPal. Las preguntas y comentarios van a la página pública de issues de GitHub; no incluyas datos personales ni de salud.',
      fundingPayPalButton: 'Donar con PayPal',
      contactLink: 'Abrir una issue en GitHub',
      footerRights: 'Todos los derechos reservados.',
      languageLabel: 'Idioma',
      themeToggleLight: 'Cambiar a modo oscuro',
      themeToggleDark: 'Cambiar a modo claro'
    },
    de: {
      badge: 'In Entwicklung · für iPad',
      heroDescription: 'Vocalis ist eine Kommunikationshilfe für das iPad, in Entwicklung, für Menschen, denen das Sprechen schwerfällt.',
      statusNote: 'Noch nicht verfügbar: Es gibt weder eine Veröffentlichung noch eine Testversion.',
      followLink: 'Fortschritt auf GitHub verfolgen',
      heroImageAlt: 'Illustration eines Tablets mit Textfeld, großen Satztasten und Lautsprechersymbol',
      nowHeading: 'Heute in der Entwicklungsversion',
      nowIntro: 'Diese Teile sind im aktuellen Code vorhanden. Sie wurden noch nicht auf einem echten iPad getestet.',
      phrasesTitle: 'Satzsammlung',
      phrasesText: 'Startsätze auf Englisch und brasilianischem Portugiesisch. Hinzufügen, bearbeiten, löschen und als Favorit markieren.',
      speakTitle: 'Laut vorlesen',
      speakText: 'Sätze werden mit den auf dem iPad installierten Stimmen gesprochen.',
      historyTitle: 'Verlauf',
      historyText: 'Gesprochene Sätze werden auf dem Gerät aufgelistet. Einzelne Einträge oder alle löschen.',
      missingHeading: 'Funktioniert noch nicht',
      missingAi: 'KI-Satzvorschläge: Es ist noch kein KI-Modell enthalten.',
      missingSpeech: 'Spracheingabe: Text muss getippt werden.',
      missingSettings: 'Einstellungs- und Personalisierungsbildschirme.',
      missingUrgent: 'Ein Schnellzugriff auf dringende Sätze.',
      missingAccess: 'Manuelle Prüfungen mit VoiceOver und Schaltersteuerung.',
      plannedHeading: 'Unser Ziel',
      plannedText: 'Vorschläge direkt auf dem Gerät, die aus einem kurzen getippten Fragment wie „Wasser wollen“ einen ganzen Satz machen, den du vor dem Sprechen prüfst. Das ist ein Ziel, keine vorhandene Funktion. Die App gibt es auf Englisch und brasilianischem Portugiesisch.',
      plannedStyle: 'Geplant: Ihr bevorzugter Ton und Wortschatz.',
      plannedSpeech: 'Geplant: Sprechen in Satzfragmenten statt Tippen.',
      plannedExplore: 'Wird geprüft: Symbole und Augensteuerung.',
      medicalHeading: 'Kein Medizinprodukt',
      medicalText: 'Vocalis stellt keine Diagnosen, behandelt nicht und ersetzt keine klinische Versorgung. Verlasse dich im Notfall nicht darauf, um Hilfe zu holen.',
      privacyHeading: 'Datenschutz',
      privacyApp: 'Der aktuelle App-Code enthält keine Netzwerkfunktionen, keine Analyse und keine Konten. Die Daten bleiben auf dem iPad und in dessen eigenen Backups.',
      privacySite: 'Diese Seite verwendet keine Cookies, keine Analyse und keine Formulare. Sie speichert Sprache und Design in deinem Browser. Sie wird über GitHub Pages bereitgestellt, und GitHub kann IP-Adressen protokollieren.',
      supportHeading: 'Projekt unterstützen',
      supportText: 'Du kannst die Entwicklung mit einer Spende über PayPal unterstützen. Fragen und Rückmeldungen gehen an die öffentliche GitHub-Issues-Seite; gib dort keine persönlichen Daten oder Gesundheitsdaten an.',
      fundingPayPalButton: 'Mit PayPal spenden',
      contactLink: 'Issue auf GitHub öffnen',
      footerRights: 'Alle Rechte vorbehalten.',
      languageLabel: 'Sprache',
      themeToggleLight: 'Zum dunklen Modus wechseln',
      themeToggleDark: 'Zum hellen Modus wechseln'
    },
    it: {
      badge: 'In sviluppo · per iPad',
      heroDescription: 'Vocalis è un ausilio per la comunicazione per iPad, in sviluppo, per persone con difficoltà a parlare.',
      statusNote: 'Non è ancora disponibile: non esiste una versione pubblica né di prova.',
      followLink: 'Segui i progressi su GitHub',
      heroImageAlt: 'Illustrazione di un tablet con un campo di testo, grandi pulsanti con frasi e il simbolo di un altoparlante',
      nowHeading: 'Oggi nella versione in sviluppo',
      nowIntro: 'Queste parti esistono nel codice attuale. Non sono ancora state provate su un iPad fisico.',
      phrasesTitle: 'Raccolta di frasi',
      phrasesText: 'Frasi iniziali in inglese e portoghese brasiliano. Aggiungi, modifica, elimina e segna le preferite.',
      speakTitle: 'Lettura ad alta voce',
      speakText: 'Le frasi vengono pronunciate con le voci installate sull’iPad.',
      historyTitle: 'Cronologia',
      historyText: 'Le frasi pronunciate sono elencate sul dispositivo. Elimina singole voci o tutte.',
      missingHeading: 'Cosa non funziona ancora',
      missingAi: 'Suggerimenti di frasi con IA: non è ancora incluso alcun modello di IA.',
      missingSpeech: 'Inserimento vocale: il testo va digitato.',
      missingSettings: 'Schermate di impostazioni e personalizzazione.',
      missingUrgent: 'Un accesso rapido alle frasi urgenti.',
      missingAccess: 'Verifiche manuali con VoiceOver e Controllo interruttori.',
      plannedHeading: 'Il nostro obiettivo',
      plannedText: 'Suggerimenti elaborati sul dispositivo che trasformino un frammento digitato, come “volere acqua”, in una frase completa, da controllare prima che venga pronunciata. È un obiettivo, non una funzione attuale. L’app è disponibile in inglese e portoghese brasiliano.',
      plannedStyle: 'In programma: il tono e il vocabolario che preferisci.',
      plannedSpeech: 'In programma: parlare per frammenti invece di digitare.',
      plannedExplore: 'Allo studio: simboli e controllo oculare.',
      medicalHeading: 'Non è un dispositivo medico',
      medicalText: 'Vocalis non fa diagnosi, non cura e non sostituisce l’assistenza clinica. Non contare sull’app per chiedere aiuto in un’emergenza.',
      privacyHeading: 'Privacy',
      privacyApp: 'Il codice attuale dell’app non include funzioni di rete, analisi o account. I dati restano sull’iPad e nei backup dell’iPad stesso.',
      privacySite: 'Questa pagina non usa cookie, analisi o moduli. Salva nel browser la lingua e il tema scelti. È ospitata su GitHub Pages e GitHub può registrare gli indirizzi IP dei visitatori.',
      supportHeading: 'Sostieni il progetto',
      supportText: 'Puoi sostenere lo sviluppo con una donazione tramite PayPal. Domande e commenti vanno nella pagina pubblica delle issue di GitHub: non inserire dati personali o sanitari.',
      fundingPayPalButton: 'Dona con PayPal',
      contactLink: 'Apri una issue su GitHub',
      footerRights: 'Tutti i diritti riservati.',
      languageLabel: 'Lingua',
      themeToggleLight: 'Passa al tema scuro',
      themeToggleDark: 'Passa al tema chiaro'
    }
  };

  function normalizeLanguageCode(code) {
    return typeof code === 'string' ? code.trim().toLowerCase() : '';
  }

  function detectBrowserLanguage(
    supported = supportedLanguages,
    fallback = defaultLanguage
  ) {
    if (typeof navigator === 'undefined') {
      return fallback;
    }

    const supportedLower = supported.map(code => code.toLowerCase());
    const preferences = Array.isArray(navigator.languages) && navigator.languages.length
      ? navigator.languages
      : navigator.language
        ? [navigator.language]
        : [];

    for (const preference of preferences) {
      const normalized = normalizeLanguageCode(preference);
      if (!normalized) continue;

      const exactIndex = supportedLower.indexOf(normalized);
      if (exactIndex !== -1) {
        return supported[exactIndex];
      }

      const base = normalized.split('-')[0];
      const partialIndex = supportedLower.findIndex(code => code.split('-')[0] === base);
      if (partialIndex !== -1) {
        return supported[partialIndex];
      }
    }

    return fallback;
  }
  globalThis.vocalisTranslations = {
    defaultLanguage,
    supportedLanguages,
    translations,
    detectBrowserLanguage
  };
})();
