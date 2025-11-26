Utils.namespace("Skilltron.model");

// This file is the javascript helper for theming support like in _ThemeColorDefinition.scss
// All accents for various themes can be found in the Object mentioned below  .

Skilltron.model.ThemeList = (function () {
    var themeList = function () {
        var themeListItems = [];

        this.getThemeList = function () {
            return themeListItems;
        };

        this.setThemeList = function (items) {
            themeListItems = items || [];
        };

        // this.init();
    };
    Utils.extend(themeList.prototype, {
        init: function () {
            /*var themeListItems = {
                disprz: {
                    accent1: '#304268',
                    accent2: '#81aec3',
                    accent1Light: "#596887",
                    accent2Light: "#9abdd0",
                    accent1Dark: "#263554",
                    accent2Dark: "#678a9d"
                },
                jazz: {
                    accent1: '#a94973',
                    accent2: '#31a9b8',
                    accent1Light: "#ba6d8f",
                    accent2Light: "#34c8c6",
                    accent1Dark: "#8c3b5f",
                    accent2Dark: "#019998"
                },
                hamstech: {
                    accent1: '#e9743f',
                    accent2: '#65a4b3',
                    accent1Light: "#f4b99f",
                    accent2Light: "#c7e3ea",
                    accent1Dark: "#d16838",
                    accent2Dark: "#3a6b77"
                },
                mahindra: {
                    accent1: '#304268',
                    accent2: '#81aec3',
                    accent1Light: "#596887",
                    accent2Light: "#9abdd0",
                    accent1Dark: "#263554",
                    accent2Dark: "#678a9d"
                },
                naspers: {
                    accent1: '#0c6db2',
                    accent2: '#6d6d6d',
                    accent1Light: "#4A90C4",
                    accent2Light: "#B0B0B0",
                    accent1Dark: "#0A578E",
                    accent2Dark: "#5C5C5C"
                },
                aakash: {
                    accent1: '#0095d1',
                    accent2: '#646464',
                    accent1Light: "#66bfe3",
                    accent2Light: "#888",
                    accent1Dark: "#0077a7",
                    accent2Dark: "#555"
                },
                imarticus: {
                    accent1: '#035642',
                    accent2: '#304652',
                    accent1Light: "#689a8e",
                    accent2Light: "#769AAD",
                    accent1Dark: "#023c2e",
                    accent2Dark: "#1C2A31"
                },
                iems: {
                    accent1: '#656565',
                    accent2: '#F5CC52',
                    accent1Light: "#858585",
                    accent2Light: "#fae5a8",
                    accent1Dark: "#454545",
                    accent2Dark: "#dcb749"
                },
                pomegranate: {
                    accent1: '#ee3432',
                    accent2: '#242424',
                    accent1Light: "#FF5351",
                    accent2Light: "#939393",
                    accent1Dark: "#CF1513",
                    accent2Dark: "#3c3c3c"
                },
                angelbroking: {
                    accent1: '#0072bc',
                    accent1Dark: '#0059A3',
                    accent1Light: '#1A8CD6',
                    accent2: '#ffcb08',
                    accent2Dark: '#E6B200',
                    accent2Light: '#FFE522'
                },
                bajaj: {
                    accent1: '#0077BD',
                    accent1Dark: '#005EA4',
                    accent1Light: '#1A91D7',
                    accent2: '#F58634',
                    accent2Dark: '#DC6D1B',
                    accent2Light: '#FFA04E',
                },
                leaderonomics: {
                    accent1: '#0066b3',
                    accent1Dark: '#004880',
                    accent1Light: '#0082e6',
                    accent2: '#F58634',
                    accent2Dark: '#DC6D1B',
                    accent2Light: '#FFA04E',
                }
            };
            this.setThemeList(themeListItems);*/
        },
        getThemeNeutralColors: function () {
            var themeNeutralColors = {
                "themeNeutral1": "#f8cf1c",
                "themeNeutral2": "#ff900f",
                "themeNeutral3": "#c92434",
                "themeNeutral4": "#00b37d",
                "themeNeutral5": "#000000",
                "themeNeutral6": "#62717a",
                "themeNeutral7": "#cbd0d3",
                "themeNeutral8": "#efefef"
            }; // Theme Neutral colors as defined for themeing in _ThemeColorDefinition.scss
            return Object.assign([], themeNeutralColors) || {};
        },
        getCurrentTheme: function () {
            // var htmlElement = document.querySelector('html');
            // var themeName = (htmlElement.classList.length > 0) ? htmlElement.classList[0] : "disprz";
            return this.getThemeNeutralColors();
        },

        getCurrentAccentColor: function () {
            var accentColor = "";
           
            try {
                accentColor = 'var(--accent)';
            } catch (e) {
                console.warn(e);
                console.warn("Error accessing theme color using getCurrentAccentColor()");
                accentColor = "#0072bc"; // Setting  to default disprz accent color if this approach fails.
            }

            return accentColor;
        }
    });

    return themeList;
})();

module.exports = Skilltron.model.ThemeList;
