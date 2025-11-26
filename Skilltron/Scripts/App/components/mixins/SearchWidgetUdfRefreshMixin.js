Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.SearchWidgetUdfRefreshMixin = {
    showLoadingText: function (allUsersData) {
        var columnKeys = this.refs.userListing.props.columns.map(function (column) {
            return column.key;
        });
        var me = this;
        allUsersData.forEach(function (userData) {
            columnKeys.forEach(function (key) {
                userData.data[key] = typeof (userData.data[key]) === "undefined" ? me.refs.userListing.cellLoadingIndicatorValue : userData.data[key];
            });
        });
        this.setState({}, function () {
            if (this.refs.userListing) {
                this.refs.userListing.refreshFilterValues(allUsersData);
            }
        });
    },

    fetchAndUpdateUDFValuesForUsers: function (renderedUsersData, allUsersData) {
        var userIds = [];
        //this.showLoadingText(allUsersData);
        allUsersData.map(function (user) {
            if (!user.udfLoaded) {
                userIds.push(parseInt(user.userId || user.data.userId));
            }
        });
        if (userIds.length === 0) {
            return;
        }

        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIds),
            callback: function (response) {
                var usersWithUserMetaData = JSON.parse(response);
                if (usersWithUserMetaData.length) {
                    usersWithUserMetaData.forEach(function (userWithUserMetaData) {
                        var userRowData = allUsersData.find(function (user) {
                            return parseInt(user.userId || user.data.userId) === userWithUserMetaData.userId;
                        });
                        if (userRowData && userRowData.data) {
                            userWithUserMetaData.userDefinedFields.forEach(function (userDefinedField) {
                                var udfPropName = Skilltron.model.UserDefinedField.getFormattedFieldKey(userDefinedField.fieldName);
                                userRowData.data[udfPropName] = userDefinedField.fieldValue;
                            });

                            if (me.props.user.managerTypeDefinitions) {
                                me.props.user.managerTypeDefinitions.forEach(function (managerType) {
                                    var managerRecord = userWithUserMetaData.managerList.find(function (manager) {
                                        return manager.managerTypeId === managerType.managerTypeId;
                                    });
                                    userRowData.data[managerType.managerTypeId] = managerRecord ? managerRecord.managerName : "";
                                });
                            }
                            userRowData.udfLoaded = true;
                        }
                    });
                    me.setState({}, function () {
                        if (me.refs.userListing) {
                            me.refs.userListing.refreshFilterValues(allUsersData);
                            //me.removeUnnecessaryLoading(allUsersData);
                        }
                    });
                }
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },

    removeUnnecessaryLoading: function (allUsersData) {
        var columnKeys = this.refs.userListing.props.columns.map(function (column) {
            return column.key;
        });
        var me = this;
        allUsersData.forEach(function (userData) {
            columnKeys.forEach(function (key) {
                userData.data[key] = userData.data[key] === me.refs.userListing.cellLoadingIndicatorValue ? "" : userData.data[key];
            });
        });
        this.setState({}, function () {
            if (this.refs.userListing) {
                this.refs.userListing.refreshFilterValues(allUsersData);
            }
        });
    }
};