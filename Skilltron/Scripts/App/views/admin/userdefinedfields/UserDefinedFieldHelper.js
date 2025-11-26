Utils.namespace("Skilltron.app");

Skilltron.app.UserDefinedFieldHelper = (function () {

    var _getUdfColumns = function (data, columns, notValidKeys) {
        var tableColumnKeys = columns.map(function (column) {
            return column.key
        })

        var toBeExcludeKeys = tableColumnKeys.concat(notValidKeys);

        var udfColumns = [];
        Object.keys(data).forEach(function (keyValue) {
            var humanizeText = Skilltron.app.UserDefinedFieldHelper.removeUnderScoreFromString(keyValue);
            if (!toBeExcludeKeys.includes(keyValue)) {
                udfColumns.push({
                    key: keyValue,
                    name: humanizeText,
                    customKey: keyValue,
                    cls: "break-long-text half-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING
                })
            }
        });

        return udfColumns;
    };

    var _removeUnderScoreFromString = function (str) {
        var words = str.split('_');
        words = words.map(function (word) {
            return word.charAt(0).toUpperCase() + word.slice(1);
        })
        return words.join(' ');
    }

    var _getUdfs = (responseData,userDefinedFields, isSortable = true, ctrCls = "") =>{       
        
        var udfWithKeyName = Skilltron.app.UserDefinedFieldHelper.getUdfWithKeyName(responseData,userDefinedFields);
        var udfColumns = []

        udfWithKeyName.forEach(function (metaField) {                
            udfColumns.push({
                key:  metaField.keyName, 
                customKey: metaField.fieldName,
                name: metaField.fieldName,                    
                cls: `break-long-text half-string-column ${ctrCls}`,
                sortable: isSortable,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            });
        });  

        return udfColumns;
    }

    var _getUdfWithKeyName = (responseData,userDefinedFields) =>{

        Object.keys(responseData).forEach(function (keyValue) { // Assigning server side key value for User Defined Fields
            userDefinedFields.forEach(function (userDefinedValue) {
                if (keyValue.replace(/\s/g, '_').toLowerCase() === userDefinedValue.fieldName.replace(/\s/g, '_').toLowerCase()) {
                    userDefinedValue.keyName = keyValue;
                }
            })
        });
        return userDefinedFields;
    }

    return {
        getUdfColumns: _getUdfColumns,
        removeUnderScoreFromString: _removeUnderScoreFromString,
        getUdfs: _getUdfs,
        getUdfWithKeyName: _getUdfWithKeyName
    };

})();

module.exports = Skilltron.app.UserDefinedFieldHelper;
