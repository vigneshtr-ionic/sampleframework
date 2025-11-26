Utils.namespace("Heuristix");

Heuristix.PeriodicActionTimer = (function () {
    var PeriodicActionTimer = function(config){
        config = config || {};

        this.periodicAction = config.periodicAction || Utils.emptyFn; // The function to invoke periodically
        this.scope = config.scope || this; // Scope for periodicAction callback function
        this.actionInterval = config.actionInterval || 60; // How often to invoke the periodicAction, in seconds

        this.tr_timeoutId = null;
    };

    Utils.extend(PeriodicActionTimer.prototype, {
        setActionInterval: function(actionInterval){
            this.actionInterval = actionInterval;
        },

        start: function(invokeImmediately){
            if (invokeImmediately === true) {
                this.periodicAction.call(this.scope);
            }

            this.tr_timeoutId = setTimeout(Utils.bindFunction(this.start, this, [true]), this.actionInterval * 1000);
        },

        kill: function() {
            if (this.tr_timeoutId) {
                clearTimeout(this.tr_timeoutId);
            }
        },

        invokeNow: function(resetTimer) {
            this.periodicAction.call(this.scope);

            if (resetTimer === true) {
                this.kill();
                this.start();
            }
        }
    });

    return PeriodicActionTimer;
})();

module.exports = Heuristix.PeriodicActionTimer;
