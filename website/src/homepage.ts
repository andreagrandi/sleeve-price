// Keep the price claims in sync with the result screen and sections 4 and 5 of prd.md.
export const homepageCopy = {
  en: {
    title: 'Vinyl price scanner for iPhone | Sleeve Price',
    description:
      'Scan a record cover or barcode with your iPhone. See the lowest asking price for each vinyl pressing on Discogs. Shipping is extra.',
    badge: 'Vinyl price scanner for iPhone',
    h1: 'Scan a sleeve. Check the price.',
    heroScreenshotAlt: 'Sleeve Price lists vinyl pressings of Low Tide Radio by The Velvet Hours from €13',
    heroScreenshotNote: '',
    stepsTitle: 'How it works',
    steps: [
      {
        title: 'Scan the cover or barcode.',
        text: 'Take a photo of the front cover or the barcode on the back. The same button reads both.',
      },
      {
        title: 'Check the search terms.',
        text: 'Edit the words Sleeve Price reads from the cover before you search Discogs. If the barcode matches just one pressing, the app opens it directly.',
      },
      {
        title: 'Compare prices by pressing.',
        text: 'Check the lowest price and how many copies are for sale. Tap a pressing to see what each seller asks for a copy.',
      },
    ],
    featuresTitle: 'Features',
    privacyText: 'You can use Sleeve Price without an account. The app has no analytics or tracking.',
    privacyLink: 'Read the privacy policy',
    downloadTitle: 'Ready for your next crate dig?',
    downloadText: 'Download Sleeve Price for iPhone before your next trip to the record shop.',
    ogImage: {
      src: '/images/home-en.png',
      alt: 'Sleeve Price for iPhone scans the cover of Low Tide Radio. Discogs listings start at €13.',
    },
  },
  it: {
    title: 'Controlla i prezzi dei vinili con iPhone | Sleeve Price',
    description:
      "Fotografa la copertina o il codice a barre con l'iPhone. Per ogni edizione del vinile vedi il prezzo più basso su Discogs. Spedizione esclusa.",
    badge: 'Scanner per vinili su iPhone',
    h1: 'Inquadra la copertina. Scopri il prezzo.',
    heroScreenshotAlt: 'Sleeve Price mostra le edizioni in vinile di Low Tide Radio dei Velvet Hours a partire da 13 €',
    heroScreenshotNote: "L'app è disponibile anche in italiano. Le schermate mostrano la versione inglese.",
    stepsTitle: 'Come funziona',
    steps: [
      {
        title: 'Fotografa la copertina o il codice a barre.',
        text: 'Usa lo stesso pulsante per fotografare la copertina o il codice a barre sul retro.',
      },
      {
        title: 'Controlla i termini di ricerca.',
        text: "Puoi correggere le parole lette sulla copertina prima di cercare su Discogs. Se il codice a barre corrisponde a una sola edizione, l'app la apre subito.",
      },
      {
        title: 'Confronta i prezzi delle edizioni.',
        text: "Controlla il prezzo più basso e quante copie sono in vendita. Tocca un'edizione per vedere quanto chiede ciascun venditore.",
      },
    ],
    featuresTitle: 'Funzioni',
    privacyText: "Puoi usare Sleeve Price senza un account. L'app non raccoglie statistiche di utilizzo e non traccia le tue attività.",
    privacyLink: "Leggi l'informativa sulla privacy in inglese",
    downloadTitle: 'A caccia di vinili?',
    downloadText: 'Scarica Sleeve Price per iPhone prima del prossimo giro al mercatino.',
    ogImage: {
      src: '/images/home-it.png',
      alt: 'Sleeve Price per iPhone inquadra la copertina di Low Tide Radio. Su Discogs le copie partono da 13 €.',
    },
  },
};

export const homepageFeatures = [
  {
    copy: {
      en: {
        title: 'Your photo stays on your iPhone.',
        text: 'Your iPhone reads the text on the cover or the EAN or UPC barcode. Sleeve Price uses those details to search Discogs without uploading your photo.',
      },
      it: {
        title: 'La foto resta sul tuo iPhone.',
        text: "L'iPhone legge il testo sulla copertina o il codice a barre EAN o UPC. Sleeve Price usa questi dati per cercare su Discogs senza inviare la foto.",
      },
    },
    screen: {
      src: '/images/screens/camera.webp',
      alt: {
        en: 'The Sleeve Price camera frames the cover of Low Tide Radio',
        it: 'La fotocamera di Sleeve Price inquadra la copertina di Low Tide Radio',
      },
    },
    detail: {
      src: '/images/details/cover-frame.webp',
      alt: {
        en: 'The frame shows where to position the cover or barcode',
        it: 'Il riquadro indica dove posizionare la copertina o il codice a barre',
      },
      width: 1120,
      height: 1270,
      size: 'w-40 md:w-48',
    },
  },
  {
    copy: {
      en: {
        title: 'See the lowest asking price.',
        text: 'The price at the top is the lowest current listing among the pressings loaded so far. It excludes shipping and does not guarantee the condition of the record.',
      },
      it: {
        title: 'Il prezzo più basso su Discogs.',
        text: "In alto trovi il prezzo più basso tra le copie in vendita delle edizioni caricate finora. La spedizione è esclusa e le condizioni del disco non sono garantite.",
      },
    },
    screen: {
      src: '/images/screens/result.webp',
      alt: {
        en: 'The lowest listed price appears above the pressings of Low Tide Radio',
        it: 'Il prezzo più basso compare sopra le edizioni di Low Tide Radio',
      },
    },
    detail: {
      src: '/images/details/result-price.webp',
      alt: {
        en: '70 vinyl copies for sale across 9 pressings, from €13',
        it: '70 copie in vendita di 9 edizioni in vinile, a partire da 13 €',
      },
      width: 1280,
      height: 650,
      size: 'w-64 md:w-72',
    },
  },
  {
    copy: {
      en: {
        title: 'Same cover, different pressings.',
        text: 'A cover alone cannot identify every pressing. Compare the country, year, label and catalogue number on the record with the details next to each price.',
      },
      it: {
        title: 'Stessa copertina, edizioni diverse.',
        text: "La copertina da sola non basta sempre a riconoscere un'edizione. Confronta il paese, l'anno, l'etichetta e il numero di catalogo del disco con i dati accanto a ogni prezzo.",
      },
    },
    screen: {
      src: '/images/screens/result.webp',
      alt: {
        en: 'The list of pressings with their prices and copies for sale',
        it: "L'elenco delle edizioni con i prezzi e il numero di copie in vendita",
      },
    },
    detail: {
      src: '/images/details/pressing-row.webp',
      alt: {
        en: 'UK 1974, Harbour Lane Records, HLP 1042, 6 copies from €39',
        it: 'Regno Unito 1974, Harbour Lane Records, HLP 1042, 6 copie a partire da 39 €',
      },
      width: 1230,
      height: 270,
      size: 'w-64 md:w-72',
    },
  },
  {
    copy: {
      en: {
        title: 'Filter by country and year.',
        text: 'Narrow the list by country of pressing and year, or show only pressings with copies for sale.',
      },
      it: {
        title: 'Filtra per paese e anno.',
        text: 'Restringi la ricerca per paese e anno di stampa oppure mostra solo le edizioni con copie in vendita.',
      },
    },
    screen: {
      src: '/images/screens/result-filtered.webp',
      alt: {
        en: 'The results show only UK pressings',
        it: 'I risultati mostrano solo le edizioni del Regno Unito',
      },
    },
    detail: {
      src: '/images/details/filter-chips.webp',
      alt: {
        en: 'The country filter is set to UK beside the year and availability filters',
        it: 'Il filtro per paese indica Regno Unito accanto ai filtri per anno e disponibilità',
      },
      width: 1260,
      height: 150,
      size: 'w-64 md:w-72',
    },
  },
  {
    copy: {
      en: {
        title: 'Open the listings on Discogs.',
        text: 'Tap a pressing to see listings and shipping costs in your chosen currency. Discogs applies your filters for minimum condition and where the seller ships from.',
      },
      it: {
        title: 'Apri gli annunci su Discogs.',
        text: "Tocca un'edizione per vedere gli annunci e le spese di spedizione nella valuta scelta. Discogs applica i filtri per lo stato di conservazione del disco e il paese di spedizione.",
      },
    },
    screen: {
      src: '/images/screens/settings.webp',
      alt: {
        en: 'The Sleeve Price settings for Discogs listings',
        it: 'Le impostazioni di Sleeve Price per gli annunci su Discogs',
      },
    },
    detail: {
      src: '/images/details/discogs-settings.webp',
      alt: {
        en: 'Currency, minimum condition and shipping origin settings',
        it: 'Scelta della valuta, delle condizioni minime e del paese di spedizione',
      },
      width: 1260,
      height: 660,
      size: 'w-64 md:w-72',
    },
  },
  {
    copy: {
      en: {
        title: 'Search without a photo.',
        text: 'If the cover has no text, type an artist and title, a barcode or a catalogue number. Your last 10 searches stay on your iPhone.',
      },
      it: {
        title: 'Cerca senza una foto.',
        text: "Se la copertina non ha scritte, inserisci l'artista e il titolo, il codice a barre o il numero di catalogo. Le ultime 10 ricerche restano sul tuo iPhone.",
      },
    },
    screen: {
      src: '/images/screens/search-by-text.webp',
      alt: {
        en: 'The text search screen in Sleeve Price',
        it: 'La schermata di ricerca testuale di Sleeve Price',
      },
    },
    detail: {
      src: '/images/details/search-fields.webp',
      alt: {
        en: 'Fields for artist, title and barcode or catalogue number',
        it: 'Campi per artista, titolo e codice a barre o numero di catalogo',
      },
      width: 1260,
      height: 720,
      size: 'w-64 md:w-72',
    },
  },
];
