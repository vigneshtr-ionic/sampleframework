Utils.namespace('Heuristix.event');

/* Simple Event model implementation adapted from http://notes.jetienne.com/2011/03/22/microeventjs.html */
Heuristix.event.Observable = (function () {

    var ObservableClass = function () {
        this.mixinProps = ['bind', 'unbind', 'fire', 'addEvent', 'hasListener', 'clearListeners'];
    };

    Utils.extend(ObservableClass.prototype, {
        addEvent: function (eventname) {
            this._events = this._events || {};
            this._events[eventname] = this._events[eventname] || [];
        },

        bind: function (event, fn, scope, config) {
            config = config || {fireOnce: false};
            config.fireOnce = (config.fireOnce !== false);

            this._events[event] = this._events[event] || [];
            var listeners = this._events[event];
            listeners.push({fn: fn, scope: scope, fireOnce: config.fireOnce});
        },

        unbind: function (event, fn) {
            if (event in this._events === false) {
                return;
            }
            var listeners = this._events[event];
            for (var i = 0, len = listeners.length; i < len; i++) {
                if (listeners[i].fn === fn) {
                    listeners.splice(i, 1);
                    break;
                }
            }
        },

        fire: function (event /* , args... */) {
            if (event in this._events === false) {
                return;
            }
            var listeners = this._events[event];
            for (var i = 0; i < listeners.length; i++) {
                listeners[i].fn.apply(listeners[i].scope || this, Array.prototype.slice.call(arguments, 1));
            }
            for (var l = listeners.length - 1; l >= 0; l--) {
                if (listeners[l].fireOnce) {
                    this.unbind(event, listeners[l].fn);
                }
            }
        },

        hasListener: function (event, fn) {
            if (event in this._events === false) {
                return false;
            }
            ;
            var listeners = this._events[event], pos = -1;
            for (var i = 0, len = listeners.length; i < len; i++) {
                if (listeners[i].fn === fn) {
                    pos = i;
                    break;
                }
            }
            return pos !== -1;
        },

        clearListeners: function (event) {
            var listeners = this._events[event];
            if (listeners && listeners.length > 0) {
                listeners.splice(0, listeners.length);
            }
        },

        mixin: function (destObject) {
            var props = this.mixinProps;
            for (var i = 0; i < props.length; i++) {
                if (typeof destObject === 'function' || typeof destObject.getConstructor === 'function') {
                    destObject.prototype[props[i]] = ObservableClass.prototype[props[i]];
                } else {
                    destObject[props[i]] = ObservableClass.prototype[props[i]];
                }
            }
        }
    });

    // Instantiate a singleton reference
    Heuristix.observable = new ObservableClass();

    return ObservableClass;
})();

module.exports = Heuristix.event.Observable;