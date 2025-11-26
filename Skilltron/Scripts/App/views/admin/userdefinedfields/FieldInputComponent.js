Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.FieldInputComponent = React.createClass({

    propTypes: {
        existingFieldNames: React.PropTypes.array,
        fieldToManipulate: React.PropTypes.object,
        onCreate: React.PropTypes.func,
        onUpdate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            existingFieldNames: [],
            fieldToManipulate: null,
            onCreate: Utils.emptyFn,
            onUpdate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            fieldName: this.props.fieldToManipulate.fieldName
        }
    },

    render: function () {
        var labelText = "",
            labelTextForEdit = "",
            inputFields = [],
            buttons = [],
            isCreation = (this.props.fieldToManipulate.fieldId === 0);

        var userField, iconCls = "", ctrCls = "", invalidUserMessage = "";

        if (!isCreation) {
            labelTextForEdit = S.getLocaleText("admin.userDefinedFields.fieldInput.currentFieldLabel");
            labelText = S.getLocaleText("admin.userDefinedFields.fieldInput.newFieldNameLabel");
            if (!this.state.fieldName || this.props.fieldToManipulate.fieldName === this.state.fieldName) {
                iconCls = "icon-xxx"; // Random icon cls to display empty icon
            } else if (this.props.existingFieldNames.contains(this.state.fieldName.toLowerCase())) {
                iconCls = "icon-alert";
                ctrCls = this.props.existingFieldNames.contains(this.state.fieldName.toLowerCase()) ? "invalid-role" : "";
                invalidUserMessage = S.getLocaleText("admin.common.alreadyExists").format(this.state.fieldName);
            } else {
                iconCls = "icon-correct";
            }
            userField =
                <SkilltronUI.util.RequiredField ctrCls="field-item" key = {102}
                                                invalidMessage={invalidUserMessage} labelItem={labelText}>
                    <SkilltronUI.util.InputWithIcon ctrCls={ctrCls}
                                                    iconCls={iconCls}
                                                    value={this.state.fieldName}
                                                    onChange={this.updateFieldName}
                                                    placeholder={S.getLocaleText("admin.userDefinedFields.fieldInput.newFiledNamePlaceholder")}/>
                </SkilltronUI.util.RequiredField>;

            inputFields.push(
                <div  key={101} className="field-item">
                    <div className="input-label-item">{labelTextForEdit}</div>
                    <input type="text" name="editFieldName" placeholder={this.props.fieldToManipulate.fieldName}
                           disabled/>
                </div>,
                userField
            );

            buttons.push(
                <AppButton buttonLabel="common.saveButton" buttonCls="action"
                           buttonIconCls="icon-save"
                           clickHandler={this.onUpdate} disabled={!this.canSave()} key={103}/>,
                <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                           buttonIconCls="icon-close-delete"
                           clickHandler={this.onCancel} key={104}/>
            );

        } else {
            labelText = "";

            if (!this.state.fieldName) {
                iconCls = "icon-xxx"; // Random icon cls to display empty icon
            } else if (this.props.existingFieldNames.contains(this.state.fieldName.toLowerCase())) {
                iconCls = "icon-alert";
                ctrCls = this.props.existingFieldNames.contains(this.state.fieldName.toLowerCase()) ? "invalid-role" : "";
                invalidUserMessage = S.getLocaleText("admin.common.alreadyExists").format(this.state.fieldName);
            } else {
                iconCls = "icon-correct";
            }

            userField =
                <SkilltronUI.util.RequiredField ctrCls="field-item"
                                                key={105}
                                                invalidMessage={invalidUserMessage}>
                    <SkilltronUI.util.InputWithIcon ctrCls={ctrCls}
                                                    iconCls={iconCls}
                                                    value = {this.state.fieldName}
                                                    onChange={this.updateFieldName}
                                                    placeholder={S.getLocaleText("admin.userDefinedFields.fieldInput.newFiledNamePlaceholder")}/>
                </SkilltronUI.util.RequiredField>;

            inputFields.push(
                userField
            );

            buttons.push(
                <AppButton buttonLabel="common.createButton" buttonCls="action" buttonIconCls="icon-add"
                           clickHandler={this.onCreate} disabled={!this.canSave()} key={106}/>
            );
        }

        return (
            <div className="user-inputs col-sm-12">
                {inputFields}
                {buttons}
            </div>);
    },

    canSave: function () {
        var currFieldName = this.state.fieldName;
        return currFieldName.length > 0 && !this.props.existingFieldNames.contains(currFieldName.toLowerCase());
    },

    onCreate: function () {
        var dataToSave = this.getFieldData();
        this.setState({
            fieldName: ""
        }, function () {
            this.props.onCreate(dataToSave);
        });
    },

    onUpdate: function () {
        var dataToSave = this.getFieldData();
        this.setState({
            fieldName: ""
        }, function () {
            this.props.onUpdate(dataToSave);
        });
    },

    updateFieldName: function (fieldName) {
        this.setState({
            fieldName: fieldName
        });
    },

    getFieldData: function () {
        return {
            fieldId: this.props.fieldToManipulate.fieldId > 0 ? this.props.fieldToManipulate.fieldId : 0,
            fieldName: this.state.fieldName
        };
    },

    onCancel: function () {
        this.setState({
            fieldName: ""
        }, function () {
            this.props.onCancel();
        });
    }
});