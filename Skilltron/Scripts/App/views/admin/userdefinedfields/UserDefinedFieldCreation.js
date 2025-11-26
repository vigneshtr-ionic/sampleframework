import InfoIconTooltip from "../../../components/InfoIconTooltip";
import PositionTypes from "../../../model/enum/PositionTypes";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
SkilltronUI.view.admin.userDefinedFieldCreation = React.createClass({
    propTypes: {
        onSave: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onListItemEdit: React.PropTypes.func,
        userDefinedField: React.PropTypes.instanceOf(Skilltron.model.UserDefinedField),
        currentUserDefinedFields: React.PropTypes.array,
        userPermissions: React.PropTypes.object
    },

    getDefaultProps: function () {
        return ({
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onListItemEdit: Utils.emptyFn,
            userDefinedField: new Skilltron.model.UserDefinedField(),
            currentUserDefinedFields: []
        });
    },

    getInitialState: function () {

        this.mandatoryCheckboxRef = null;
        this.sensitiveCheckboxRef = null;

        return ({
            convertedToListFromString: false,
            saveEnabled: false,
            fieldNameError: false,
            userDefinedField: new Skilltron.model.UserDefinedField(this.props.userDefinedField),
            isDuplicate: false,
            fieldTypeChanged: false
        });
    },

    render: function () {
        // TODO:
        var fieldTypes = Object.values(Skilltron.model.UserDefinedField.FieldTypes); // Currently Supported Field Types
        var currentFieldTypeIndex = fieldTypes.findIndex(function (type) {
                return type === this.state.userDefinedField.getFieldType();
            }, this) || 0;
        
        let toDisableSensitiveField = this.state.userDefinedField.isMandatory || this.props.userDefinedField?.fieldId !== 0 || !(this.props.userPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS));
        return (
            <div
                className="user-defined-field-creation col-xs-12 col-md-offset-1 col-md-10 col-lg-offset-2 col-lg-8 data-input-form">
                <div className="heading text-center">{this.getMessages("title")}</div>
                <div className="input-item">
                    <SkilltronUI.util.RequiredField
                        invalidMessage={(this.state.fieldNameError) ? this.getMessages("fieldNameError") : ""}
                        ctrCls="input-item half-width" labelItem={this.getMessages("fieldName")}>
                        <SkilltronUI.util.InputWithIcon value={this.state.userDefinedField.getFieldName()}
                                                        onChange={this.validateFieldName}/>
                    </SkilltronUI.util.RequiredField>
                    <SkilltronUI.util.RequiredField ctrCls="input-item half-width" labelItem={this.getMessages("fieldType")}>
                        <SkilltronUI.util.Dropdown items={fieldTypes} onSelect={this.updateFieldType}
                                                   defaultItemIndex={currentFieldTypeIndex}/>
                    </SkilltronUI.util.RequiredField>
                </div>
                { (this.state.userDefinedField.isListType() && this.props.userDefinedField.isNew()) ? this.renderListBuilder() : "" }
                <div className="input-item full-width udf-checkbox-container">
                    <div>
                        <SkilltronUI.util.TooltipOnDisabledWrapper
                            canShowTooltip={this.props.userDefinedField?.fieldId === 0 && this.state.userDefinedField.isSensitive}
                            tooltipMessage={this.getMessages("mandatoryTooltip")}
                            containerRef={this.mandatoryCheckboxRef}
                            ctrCls={"udf-checkbox-tooltip-message"}
                            position={PositionTypes.RIGHT}
                        >
                            <div className="checkbox-wrapper">
                                <SkilltronUI.util.Checkbox
                                    checked={this.state.userDefinedField.isMandatory}
                                    onCheckboxChange={this.toggleMandatory}
                                    disabled={this.state.userDefinedField.isSensitive}
                                    cls="mandatory-box"
                                />
                                <div className={`checkbox-help-text ${this.state.userDefinedField.isSensitive && 'disabled'}`}>{this.getMessages("mandatory")}</div>
                            </div>
                        </SkilltronUI.util.TooltipOnDisabledWrapper>
                    </div>
                    {
                        (this.props.userPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS))
                        &&
                        (
                            <div className="sensitive-box">
                                <SkilltronUI.util.TooltipOnDisabledWrapper
                                    canShowTooltip={this.state.userDefinedField.isMandatory && this.props.userDefinedField?.fieldId === 0}
                                    tooltipMessage={this.getMessages("sensitiveTooltip")}
                                    containerRef={this.sensitiveCheckboxRef}
                                    ctrCls={"udf-checkbox-tooltip-message"}
                                    position={PositionTypes.RIGHT}
                                >
                                    <div className="checkbox-wrapper">
                                        <SkilltronUI.util.Checkbox 
                                            checked={this.state.userDefinedField.isSensitive}
                                            onCheckboxChange={this.toggleSensitivity} 
                                            cls="mandatory-box"
                                            disabled={toDisableSensitiveField}/>
                                        <div className={`checkbox-help-text ${(!this.state.userDefinedField.isSensitive && toDisableSensitiveField) && 'disabled'}`}>{this.getMessages("sensitive")}</div>
                                    </div>
                                </SkilltronUI.util.TooltipOnDisabledWrapper>
                                <InfoIconTooltip
                                    tooltipCls={"sensitive-udf-checkbox-tooltip"}
                                    position={Skilltron.model.PositionTypes.RIGHT}
                                    tooltipMessage={S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.sensitiveUDFTooltipMsg")}
                                />
                            </div>
                        )
                        
                    }
                </div>
                <div className={"text-center full-width button-container {0}".format((this.state.userDefinedField.isListType() && !this.props.userDefinedField.isNew()) ? "border-line" : "")}>
                    <AppButton buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel} buttonLabel="common.cancelButton"/>
                    <AppButton buttonCls="action" buttonIconCls="icon-save"
                               buttonLabel={this.getMessages("createButtonLabel")}
                               clickHandler={this.saveNewUserDefinedField}
                               disabled={this.state.isDuplicate || (!(this.state.saveEnabled && this.state.userDefinedField.getFieldName().trim().length > 0))}/>
                </div>
                { (this.state.userDefinedField.isListType() && !this.props.userDefinedField.isNew()) ? this.renderListBuilder() : "" }
            </div>
        );
    },

    renderListBuilder: function() {
        var toRender = "";
        var builderElement = <SkilltronUI.view.admin.ListBuilder listItems={this.getListValues()}
                                                                 field={this.state.userDefinedField}
                                                                 onChange={this.updateAllowedValues}
                                                                 onFieldValueUpdate={this.udpateListValue}
                                                                 key={"build-list-" + this.state.userDefinedField.getFieldType()}
                                                                 showAddList={!this.state.fieldTypeChanged}/>;

        if(this.props.userDefinedField.isNew()) {
            toRender = builderElement;
        } else {
            toRender =  <div className={"edit-allowed-values-ctr"}>
                <div className="heading text-center">{S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.editAllowedValuesTitle").format(this.props.userDefinedField.getFieldName())}</div>
                {builderElement}
            </div>
        }
        return toRender;
    },

    udpateListValue: function (oldValue,updatedValue) {
        var index = this.state.userDefinedField.values.findIndex(function(item){
            return (item === oldValue);
        });
        if(index > -1){
            this.state.userDefinedField.values[index] = updatedValue;
        }
    },

    updateAllowedValues: function (allowedValues) {
        this.state.userDefinedField.setAllowedValues(allowedValues);
        this.props.onListItemEdit(allowedValues);
    },

    updateFieldType: function (value) {
        var newFieldData = new Skilltron.model.UserDefinedField(this.state.userDefinedField);
        newFieldData.setFieldType(value.label);
        if (newFieldData.fieldId > 0) {
            var isfieldTypeChanged = !this.state.fieldTypeChanged;
        }

        this.setState({
            saveEnabled: true,
            userDefinedField: newFieldData,
            convertedToListFromString: this.props.userDefinedField.isStringType() &&
            value.label === Skilltron.model.UserDefinedField.FieldTypes.LIST,
            fieldTypeChanged: isfieldTypeChanged
        });
    },

    saveNewUserDefinedField: function () {
        this.props.onSave(this.state.userDefinedField);
    },

    toggleMandatory: function () {
        var newFieldData = new Skilltron.model.UserDefinedField(this.state.userDefinedField);
        newFieldData.setMandatory(!newFieldData.isMandatory);
        this.setState({
            saveEnabled: true,
            userDefinedField: newFieldData
        });
    },

    validateFieldName: function (value) {
        if (value.trim().length < 1) {
            this.state.userDefinedField.setFieldName(value.trim());
            this.setState({
                fieldNameError: true,
                saveEnabled: false,
                isDuplicate: false
            });
        }
        else {
            var currentPresentField = this.props.currentUserDefinedFields.filter(function(udf){
                return value.toLowerCase().trim() === udf.fieldName.toLowerCase()
            })
            if(currentPresentField.length === 0){
                this.state.userDefinedField.setFieldName(value.trim());
                this.setState({
                    fieldNameError: false,
                    saveEnabled: true,
                    isDuplicate: false
                });
            }else{
                this.state.userDefinedField.setFieldName(value.trim());
                this.setState({
                    fieldNameError: true,
                    saveEnabled: false,
                    isDuplicate: true
                });
            }
        }
    },

    getMessages: function (key) {
        var messages = {
            title: this.props.userDefinedField.isNew() ?
                S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.title.add") :
                S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.title.edit").format(this.props.userDefinedField.getFieldName()),
            fieldNameError: this.state.isDuplicate ? S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.fieldNameExistsMsg") : S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.enterValidFieldNameMsg"),
            fieldName: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.fieldNameColumnHeading"),
            fieldType: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.fieldType"),
            mandatory: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.mandatoryLabel"),
            createButtonLabel: (this.props.userDefinedField.fieldId !== 0) ? S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.updateText") : S.getLocaleText("common.saveButton"),
            cancelButtonLabel: S.getLocaleText("common.cancelButton"),
            sensitive: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.sensitiveLabel"),
            mandatoryTooltip: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.mandatoryFieldDisabledTooltipMsg"),
            sensitiveTooltip: S.getLocaleText("admin.userDefinedFields.userDefinedFieldsView.creation.sensitiveFieldDisabledTooltipMsg")
        };
        return messages[key] ? messages[key] : false;
    }, // TODO: Used as a function to make localization easier. To Remove this function.

    getListValues: function () {
        var toReturn = [];
        if (this.props.userDefinedField.isListType()) {
            toReturn = this.state.userDefinedField.allowedValues;
        }
        else {
            toReturn = this.state.userDefinedField.values.map(function (value) {
                var allowedValue = {};
                allowedValue.fieldId = this.state.userDefinedField.fieldId;
                allowedValue.listItemValue = value;
                allowedValue.isAssignedToUsers = true;
                return new Skilltron.model.UserDefinedFieldListItem(allowedValue);
            }, this);
        }
        return toReturn;
    },

    cancelNewuserDefinedField: function () {
        this.props.onCancel(this.state.userDefinedField);
    },

    toggleSensitivity: function () {
        var newFieldData = new Skilltron.model.UserDefinedField(this.state.userDefinedField);
        newFieldData.setSensitivity(!newFieldData.isSensitive);
        this.setState({
            saveEnabled: true,
            userDefinedField: newFieldData
        });
    }

});
