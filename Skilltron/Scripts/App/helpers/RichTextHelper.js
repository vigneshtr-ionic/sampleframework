Utils.namespace("Skilltron.app");

Skilltron.app.RichTextHelper = (function () {
    const _convertStringToRichText = (inputString) => {
        const newLineSplit = inputString.split("\n");
        return "<p>"+newLineSplit.join("&nbsp;</p><p>")+"</p>"
    };

    return {
        convertStringToRichText: _convertStringToRichText,
    };

})();
