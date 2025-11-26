Utils.namespace('Heuristix.event');

Heuristix.event.ApplicationEvents = (function (parentClass) {

    var ApplicationEventsClass = function () {
        parentClass.call(this);

        this.addEvent("ajax:success");
        this.addEvent("ajax:failure"); // Event to be fired with failurecode and error text recvd
    };

    Utils.extendClass(parentClass, ApplicationEventsClass);

    // Instantiate a singleton reference
    Heuristix.appEvents = new ApplicationEventsClass();

    return ApplicationEventsClass;

})(Heuristix.event.Observable);

module.exports = Heuristix.event.ApplicationEvents;
