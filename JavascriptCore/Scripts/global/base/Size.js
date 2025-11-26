Utils.namespace("Heuristix");

Heuristix.Size = (function () {

    var SizeClass = function (w, h) {
        if (Utils.isObject(w)) {
            var obj = w;
            return new SizeClass(obj.width, obj.height);
        }
        this.width = w || 0;
        this.height = h || 0;
        return this;
    };

    Utils.extend(SizeClass.prototype, {
        constructor: SizeClass,

        getConstructor: function () {
            return "Heuristix.Size";
        },

        round: function () {
            this.width = Math.round(this.width);
            this.height = Math.round(this.height);
        },

        ceil: function () {
            this.width = Math.ceil(this.width);
            this.height = Math.ceil(this.height);
        },

        set: function (obj) {
            if (obj.width != null) this.width = obj.width;
            if (obj.height != null) this.height = obj.height;
        },

        resizeTo: function (newW, newH) {
            this.width = newW;
            this.height = newH;
        },

        resizeBy: function (deltaW, deltaH) {
            this.width += deltaW;
            this.height += deltaH;
        },

        // Returns true if 'this' size is SMALLER than the 'passed-in' size. Size A is SMALLER than size B, if A's width and height are SMALLER than B's.
        isSmallerThan: function (size) {
            return this.width <= size.width && this.height <= size.height;
        },

        getAspectRatio: function () {
            return this.width / this.height;
        },

        getArea: function () {
            return this.width * this.height;
        },

        toString: function () {
            return String.format('width = {0}, height = {1})', this.width, this.height);
        }
    });


    //// STATIC functions
    SizeClass.round = function (s) {
        return new Heuristix.Size(Math.round(s.width), Math.round(s.height));
    };

    return SizeClass;

})();

module.exports = Heuristix.Size;
