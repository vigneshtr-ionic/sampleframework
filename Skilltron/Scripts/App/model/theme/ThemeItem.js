Utils.namespace("Skilltron.model");


Skilltron.model.ThemeItem = (function (){
    var themeitemClass = function(theme){
        theme = theme || {};
        this.accent1 = theme.accent1 || '';
        this.accent2 = theme.accent2 || '';
        this.themeName = theme.themeName || '';
    };

    return themeitemClass;
})();


module.exports = Skilltron.model.ThemeItem;