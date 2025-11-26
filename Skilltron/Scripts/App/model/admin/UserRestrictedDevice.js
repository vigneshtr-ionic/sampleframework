/**
 * Created by ragu on 11-01-2017.
 */
Utils.namespace("Skilltron.model");

Skilltron.model.RestrictedDevice = (function()
{
    var restrictedDeviceClass = function(restrictedDevice)
    {
        restrictedDevice = restrictedDevice || {};
        this.deviceRestrictionId = restrictedDevice.deviceRestrictionId || 0;
        this.userId = restrictedDevice.userId || 0;
        this.deviceId = restrictedDevice.deviceId || "";
        this.updatedOn = restrictedDevice.updatedOn;
        this.userName = restrictedDevice.userName || "";
        this.userFullName = restrictedDevice.userFullName || "";
    }
})();