Utils.namespace("Skilltron.app");

Skilltron.app.DateHelper = (function () {   
    var _getTimezoneOffsetInMinutes = function () {
        return new Date().getTimezoneOffset();
    };

    var _getFormatedToHrsMinsString = function (seconds = 0) {
        var text = "";
        var hours = Math.floor(seconds / 3600);
        var minutes = Math.ceil(seconds % 3600 / 60);
        if(minutes === 60) {
            minutes = 0;
            hours++;
        }

        if (hours > 0) {
            var hoursText = hours === 1 ? S.getLocaleText("common.hr") : S.getLocaleText("common.hrs");
            text += hours + " " + hoursText + " ";
        }
        if (minutes > 0) {
            var minutesText = minutes === 1 ? S.getLocaleText("common.min") : S.getLocaleText("common.mins");
            text += minutes + " " + minutesText + " ";
        }

        return text;
    };

    return {
        getTimezoneOffsetInMinutes: _getTimezoneOffsetInMinutes,
        getFormatedToHrsMinsString: _getFormatedToHrsMinsString,
    };

})();
