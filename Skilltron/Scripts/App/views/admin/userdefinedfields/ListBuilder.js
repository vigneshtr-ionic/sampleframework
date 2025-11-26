Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ListBuilder = React.createClass({
    propTypes: {
        listItems: React.PropTypes.array,
        field: React.PropTypes.object.isRequired,
        onChange: React.PropTypes.func,
        onFieldValueUpdate: React.PropTypes.func,
        showAddList: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return ({
            listItems: [],
            field: 0,
            onChange: Utils.emptyFn,
            onFieldValueUpdate: Utils.emptyFn,
            showAddList: true
        });
    },

    getInitialState: function () {
        return ({
            listItems: [].concat(this.props.listItems),    // De Coupling prop and state
            selectedListItemIndex: this.props.listItems.length - 1,
            selectedListItemValue: '',
            valueError: false,
            addInProgress: false,
            isDuplicateUdfValue: false,
            listItemIdBeingDeleted: 0,
            listItemIdToEdit: 0
        });
    },

    render: function () {
        return (
            <div key={"list-container-" + this.state.listItems.length} className={"list-builder-container {0}".format(this.props.showAddList? "list-with-add-builder" : "")}>
                <span className="input-label-item">{S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.allowedValuesText")}</span>
                {this.buildListToDisplay()}
                {this.props.showAddList ? this.renderAddListValueForm() : ""}
            </div>
        );
    },

    buildListToDisplay: function () {
        if (this.state.listItems.length === 0) {
            return <div className={'listing-container'}/>
        }

        var listItems = this.state.listItems;

        listItems.sort(function(a, b){
            var x = a.listItemValue.toLowerCase();
            var y = b.listItemValue.toLowerCase();
            if (x < y) {return -1;}
            if (x > y) {return 1;}
            return 0;
        });

        return (
            <div id={'list-container'} className={'listing-container'}>
                <SkilltronUI.util.VirtualizedList
                    listData={listItems}
                    listItem={this.renderListItem}
                    parentId={'list-container'}
                    rowClassName={'single-listing-item-parent'}
                    overscanRowCount={20}/>
            </div>
        )
    },

    renderListItem: function (listItem) {
        var me = this;
        var value = listItem.listItemValue;

        var titleAttribute = me.state.listItemIdBeingDeleted > 0 ? {tooltipText: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.fieldValueCannotDeletedMsg")} : {};

        if (this.state.listItemIdToEdit === listItem.listItemId) {
            return (
                <div className="single-listing-item" key={listItem.listItemId}>
                    <SkilltronUI.util.RequiredField ctrCls="edit-item-input"
                                                invalidMessage={(this.state.valueError && this.state.listItemIdToEdit !== 0) ? this.getMessages("fieldValueError") : ""}>
                        <SkilltronUI.util.InputWithIcon value={me.state.selectedListItemValue}
                                                    ctrCls="single-list-value"
                                                    onChange={me.validateValue}/>
                    </SkilltronUI.util.RequiredField>
                    <div className="listbuilder-icons-container">
                        <AppButton buttonIconCls="icon-correct" buttonCls="action correction-icon"
                                   clickHandler={me.updateListItem}
                                   disabled={me.state.valueError}/>
                        <AppButton buttonIconCls="icon-wrong" buttonCls="secondary-button deletion-icon"
                                   clickHandler={me.removeEditMode}/>
                    </div>
                </div>
            );
        } else {
            return (
                <div className="single-listing-item" key={listItem.listItemId}>
                    <div className="single-list-value">{value.toString()}</div>
                    <div className="listbuilder-icons-container">
                        <AppButton buttonIconCls="icon-edit" clickHandler={me.editItem}
                                   buttonData={listItem.listItemId}/>
                        {me.state.listItemIdBeingDeleted === listItem.listItemId ?
                            <div className="loading-spinner deletion-spinner"/> :
                            <AppButton buttonIconCls="icon-trash"
                                       buttonData={listItem.listItemId} clickHandler={me.deleteItem}
                                       {...titleAttribute}
                                       disabled={me.state.listItemIdBeingDeleted > 0}/>
                        }
                    </div>
                </div>
            );
        }

    },

    renderAddListValueForm: function () {
        var cannotAdd = (this.state.addInProgress || this.state.selectedListItemValue.length === 0 ||
        this.state.listItemIdBeingDeleted > 0 || this.state.disableAddToList || this.state.listItemIdToEdit !== 0);

        return (
            <div className="add-list-container list-input">
                <SkilltronUI.util.RequiredField ctrCls="new-item-input"
                                                invalidMessage={(this.state.valueError && this.state.listItemIdToEdit === 0) ? this.getMessages("fieldValueError") : ""}>
                    <SkilltronUI.util.InputWithIcon value={this.state.selectedListItemValue} disabled={this.state.listItemIdToEdit !== 0}
                                                    onChange={this.validateValue}/>
                </SkilltronUI.util.RequiredField>
                {this.state.addInProgress ?
                    <div className="loading-spinner addition-spinner"/> :
                    <AppButton buttonCls="action" buttonIconCls="icon-add" buttonLabel={S.getLocaleText("common.add")}
                               clickHandler={this.addToList} disabled={cannotAdd}/>
                }
            </div>);
    },

    editItem: function (e, listItemIdToEdit) {
        var currentList = this.state.listItems;
        var listItemBeingEdited = currentList.find(function (item) {
            return item.listItemId === listItemIdToEdit;
        }, this);

        this.setState({
            valueError: false,
            listItemIdToEdit: listItemIdToEdit,
            selectedListItemValue: listItemBeingEdited.listItemValue
        });
    },

    removeEditMode:function () {
        this.setState({
            valueError:false,
            listItemIdToEdit: 0,
            selectedListItemValue: ""
        });
    },

    addToList: function () {
        var listItemToSave = new Skilltron.model.UserDefinedFieldListItem({
            listItemValue: this.state.selectedListItemValue,
            fieldID: this.props.field.fieldId
        });

        var currentList = this.state.listItems;
        if (this.props.field.fieldId === 0) {
            currentList.push(listItemToSave);
            this.setState({
                selectedListItemValue: "",
                listItems: currentList
            }, function () {
                this.props.onChange(currentList);
            });
            return;
        }

        this.setState({
            addInProgress: true
        });

        var me = this;
        var saveUserField = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/updateUserDefinedFieldListItem"),
            parameterString: JSON.stringify({
                listItemValue: this.state.selectedListItemValue,
                fieldID: this.props.field.fieldId
            }),
            callback: function (data) {
                var newListItemId = JSON.parse(data);
                listItemToSave.setListItemId(newListItemId);
                currentList.push(listItemToSave);
                Skilltron.app.StaticDataHelper.clearCacheForUDFFieldsAllowedValues(me.props.field.fieldId);
                me.setState({
                    listItems: currentList,
                    selectedListItemIndex: (currentList.length - 1),
                    selectedListItemValue: "",
                    valueError: false,
                    addInProgress: false
                }, function () {
                    me.props.onChange(currentList);
                });
            }
        });
        saveUserField.submitRequest({
            errorHandler: function () {
                me.setState({
                    addInProgress: false
                })
            }
        });
    },

    updateListItem: function () {
        var currentList = this.state.listItems;
        var listItemBeingEdited = currentList.find(function (item) {
            return item.listItemId === this.state.listItemIdToEdit;
        }, this);

        var listItemToSave = new Skilltron.model.UserDefinedFieldListItem({
            listItemValue: this.state.selectedListItemValue,
            fieldID: this.props.field.fieldId,
            listItemId: this.state.listItemIdToEdit
        });

        var me = this;
        var saveUserField = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/updateUserDefinedFieldListItem"),
            parameterString: JSON.stringify(listItemToSave),
            callback: function (data) {
                var updatedFieldInfo = JSON.parse(data);

                me.props.onFieldValueUpdate(listItemBeingEdited.listItemValue,me.state.selectedListItemValue)
                listItemBeingEdited.listItemValue = me.state.selectedListItemValue;
                Skilltron.app.StaticDataHelper.clearCacheForUDFFieldsAllowedValues(listItemToSave.fieldID);
                me.setState({
                    listItems: currentList,
                    selectedListItemValue: "",
                    valueError: false,
                    listItemIdToEdit: 0
                },function () {
                    me.props.onChange(currentList);
                });
            }
        });
        saveUserField.submitRequest();
    },

    deleteItem: function (e, listItemIdToDelete) {
        var currentList = this.state.listItems;
        if (this.props.field.fieldId === 0) {
            var itemToRemove = currentList.findAndRemove(function (listItem) {
                return listItem.listItemId === listItemIdToDelete;
            }, this);
            if (itemToRemove) {
                this.setState({
                    listItems: currentList
                }, function () {
                    this.props.onChange(currentList);
                });
            }
            return;
        }

        this.setState({
            listItemIdBeingDeleted: listItemIdToDelete
        });

        // Build AJAX call to delete list item
        var me = this; // for AJAX call.
        var deleteUserFieldListItem = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/deleteUserDefinedFieldListItem/{0}"
                .format(listItemIdToDelete)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var removedItem = currentList.findAndRemove(function (listItem) {
                    return listItem.listItemId === listItemIdToDelete;
                }, this);

                if (removedItem) {
                    me.setState({
                        listItems: currentList,
                        selectedListItemIndex: currentList.length,
                        valueError: false,
                        listItemIdBeingDeleted: 0
                    }, function () {
                        me.props.onChange(currentList);
                    });
                }
                Skilltron.app.StaticDataHelper.clearCacheForUDFFieldsAllowedValues(me.props.field.fieldId);
            }
        });
        deleteUserFieldListItem.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                me.setState({listItemIdBeingDeleted: 0})
                if(response.errorCode===Skilltron.model.AppViewTypes.AdminSkillConfiguration.MAPPED_WITH_KPI)
                    Skilltron.app.AppHelper.showUserAlert({messageText:  S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.udfListWithKPIMappingDeletionAlert")});
                else if(response.errorCode===Skilltron.model.AppViewTypes.AdminSkillConfiguration.MAPPED_WITH_CONTENT_PERMISSION)
                    Skilltron.app.AppHelper.showUserAlert({messageText:  S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.udfListWithContentPermissionDeletionAlert")});
                else
                    Skilltron.app.AppHelper.showUserAlert({messageText: response.message});
            }
        });
    },

    isDuplicateValue: function(value) {
        var isEditMode = this.state.listItemIdToEdit != 0;
        return this.state.listItems.find((item)=> !(isEditMode && this.state.listItemIdToEdit === item.listItemId) && item.listItemValue.toUpperCase() === value.trim().toUpperCase());
    },

    validateValue: function (value) {
        if (value.trim().length < 1) {
            this.setState({
                valueError: true,
                isDuplicateUdfValue: false,
                disableAddToList: true,
                selectedListItemValue: value.trim()
            });
        }
        else if(this.isDuplicateValue(value))
        {
            this.setState({
                valueError: true,
                isDuplicateUdfValue: true,
                disableAddToList: true,
                selectedListItemValue: value.trim()
            });
        }
        else {
            this.setState({
                valueError: false,
                isDuplicateUdfValue: false,
                disableAddToList: false,
                selectedListItemValue: value.trim()
            });
        }
    },

    cancelEditScreen: function () {
        this.setState({
            listItemIdToEdit: 0
        });
    },

    getMessages: function (key) {
        var messages = {
            addToList: this.state.isEdit ? S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.updateText") : S.getLocaleText("common.add"),
            fieldValueError: this.state.isDuplicateUdfValue ? S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.valueExistsMsg") : S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.enterValidFieldValueMsg"),
        };

        return messages[key] ? messages[key] : false;
    } // TODO: localization support and remove this function

});
