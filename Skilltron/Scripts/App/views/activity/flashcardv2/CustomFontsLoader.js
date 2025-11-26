const loadCustomFontsForFlashcard = () => {
    const fontsUrl = [
        "https://fonts.googleapis.com/css?family=Roboto:400,300,300italic,400italic,700,700italic&subset=latin,vietnamese,latin-ext,cyrillic,cyrillic-ext,greek-ext,greek",
        "https://fonts.googleapis.com/css?family=Oswald:400,300,700&subset=latin,latin-ext",
        "https://fonts.googleapis.com/css?family=Montserrat:400,700",
        "https://fonts.googleapis.com/css?family=Open+Sans+Condensed:300,300italic,700&subset=latin,greek,greek-ext,vietnamese,cyrillic-ext,cyrillic,latin-ext",
        "https://fonts.googleapis.com/css?family=Lato",
        "https://fonts.googleapis.com/css?family=Source+Sans+Pro",
        "https://fonts.googleapis.com/css?family=Raleway"
    ];
    fontsUrl.forEach((url) => {
        const link = document.createElement("link");
        link.setAttribute("rel", "stylesheet");
        link.setAttribute("type", "text/css");
        link.setAttribute("href", url);
        document.getElementsByTagName("head")[0].appendChild(link);
    })
}

loadCustomFontsForFlashcard();
