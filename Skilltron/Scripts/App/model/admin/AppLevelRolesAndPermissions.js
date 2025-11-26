Utils.namespace("Skilltron.model");

Skilltron.model.AppLevelRolesAndPermissions = (function () {

    var RolesClass = function (config) {
        config = config || {};
        this.oldRoleName = config.oldRoleName || "";
        this.roleName = config.roleName || "";
        this.associatedContextName = config.associatedContextName || "";
        this.permissions = config.permissions || [];

    };

    return RolesClass;
}) ();

module.exports = Skilltron.model.AppLevelRolesAndPermissions;