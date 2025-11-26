Utils.namespace("Heuristix");

Heuristix.Point = (function () {

    var PointClass = function (x, y) {
        if (Utils.isObject(x)) {
            var obj = x;
            return new PointClass(obj.x, obj.y);
        }
        this.x = x || 0;
        this.y = y || 0;
        return this;
    };

    Utils.extend(PointClass.prototype, {
        constructor: PointClass,

        getConstructor: function() {
            return "Heuristix.Point";
        },

        set: function(obj) {
            if (obj.x != null) this.x = obj.x;
            if (obj.y != null) this.y = obj.y;
        },

        round: function() {
            this.x = Math.round(this.x);
            this.y = Math.round(this.y);
        },

        shift: function(newX, newY) {
            this.x = newX;
            this.y = newY;
        },

        shiftBy: function(deltaX, deltaY) {
            this.x += deltaX;
            this.y += deltaY;
        },

        mirror: function() {
            this.x *= -1;
            this.y *= -1;
        },

        // Returns true if 'this' point is GREATER than the 'passed-in' point. Point A is GREATER than point B, if A to the right and bottom of B.
        isGreaterThan: function(point) {
            return this.x >= point.x && this.y >= point.y;
        },

        // Returns true if 'this' point is LESSER than the 'passed-in' point. Point A is LESSER than point B, if A to the left and top of B.
        isLesserThan: function(point) {
            return this.x <= point.x && this.y <= point.y;
        },

        sameAs: function(pointToCheck) {
            return (this.x === pointToCheck.x && this.y === pointToCheck.y);
        },

        toString: function() {
            return String.format('({0}, {1})', this.x, this.y);
        }

    });


    //// STATIC functions
    PointClass.round = function (pt) {
        return new PointClass(Math.round(pt.x), Math.round(pt.y));
    };
    
    return PointClass;

})();

module.exports = Heuristix.Point;
