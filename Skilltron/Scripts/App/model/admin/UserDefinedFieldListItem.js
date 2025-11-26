Utils.namespace("Skilltron.model");

Skilltron.model.UserDefinedFieldListItem = (function () {
    var UserFieldListItemClass = function(config){
        config = config || {};
        this.listItemId = config.listItemId || parseInt(Math.random() * 100000);
        this.fieldID = config.fieldID || 0;
        this.listItemValue = config.listItemValue || "";
        this.listItemCondition = config.listItemCondition || "";
        this.isAssignedToUsers = config.isAssignedToUsers || false;

        this.isNewItem = config.listItemId === 0;
    };

    Utils.extend(UserFieldListItemClass.prototype, {
        isAssigned: function(){
            return this.isAssignedToUsers;
        },

        setListItemValue: function(value){
            this.listItemValue = value;
        },

        setListItemId: function (listItemId) {
            this.isNewItem === false;
            this.listItemId = listItemId;
        },

        isNew: function() {
            return this.isNewItem === true;
        }
    });

    return UserFieldListItemClass;
})();

module.exports = Skilltron.model.UserDefinedFieldListItem;