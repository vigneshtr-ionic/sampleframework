import React, { Component } from "react";

class UserLicenseField extends Component {
    constructor(props) {
        super(props);
        this.state = {
            isToastShown: false,
            showToast: false,
            canShownToolTip: false,
            tooltipPosition: {},
            userDefinedFields: [...this.props.userDefinedFields],
            initialListItemId: 0
        };
    }

    componentDidMount = () => {
        var userLicenseUdfId = this.props.user.getUserLicenseUdfId();
        const userLicenseUdf = this.state.userDefinedFields.find(
            (item) => item.fieldId === userLicenseUdfId
        );
        this.setState({
            initialListItemId: userLicenseUdf.fieldValues?.[0]
        });
        if (!this.props.isUserCreation || !userLicenseUdfId) {
            return;
        }
        if (userLicenseUdf?.allowedValues?.length !== 1) {
            return;
        }
        const firstListItem = userLicenseUdf?.allowedValues[0];
        this.setUserLicense({
            label: firstListItem.listItemValue,
            value: firstListItem.listItemId,
        });
    };

    constructDropdownOptions = (udf) => {
        return udf.allowedValues.map((item) => ({
            value: item.listItemId,
            label: item.listItemValue,
        }));
    };

    setUserLicense = (selectedOption) => {
        const userLicenseUdfId = this.props.user.getUserLicenseUdfId();
        const userDefinedFields = [...this.state.userDefinedFields];
        const udfItemIndex = this.state.userDefinedFields.findIndex(
            (item) => item.fieldId === userLicenseUdfId
        );
        userDefinedFields[udfItemIndex].fieldValues[0] = selectedOption.value;

        var me = this;
        this.setState(
            {
                userDefinedFields: userDefinedFields,
                isToastShown: true,
                showToast: !this.state.isToastShown && !this.props.isEditUser,
            },
            () => {
                this.props.setUserDefinedFields(me.state.userDefinedFields);
                if (!!me.state.showToast) {
                    me.toastTimeout = setTimeout(() => {
                        me.hideToast();
                    }, 10000);
                }
            }
        );
    };

    showTooltip = (e) => {
        const div = e.currentTarget.getBoundingClientRect();
        this.setState({
            canShownToolTip: true,
            tooltipPosition: { top: div.y, left: div.x },
        });
    };

    hideTooltip = (e) => {
        this.setState({
            canShownToolTip: false,
            tooltipPosition: {},
        });
    };

    showToast = () => {
        this.setState({
            showToast: true,
        });
    };

    hideToast = () => {
        this.setState({
            showToast: false,
        });
    };

    render = () => {
        var userLicenseUdfId = this.props.user.getUserLicenseUdfId();
        var licenseTypesUdfIds = this.props.user.getLicenseTypes();
        if (!userLicenseUdfId) {
            return null;
        }
        const udfItem = this.state.userDefinedFields.find((item) => item.fieldId === userLicenseUdfId);
        const canChangeLicense = this.state.initialListItemId == licenseTypesUdfIds["No_License_Assigned"] && this.props.isEditUser && this.props.userStatus == 1;
        let renderUdfItemValue = null;
        if ((!this.props.isUserCreation && !canChangeLicense) ||udfItem?.allowedValues?.length === 1 ) {
            const selectedValue = udfItem?.allowedValues.find((item) => item.listItemId === parseInt(udfItem.fieldValues?.[0] || 0))?.listItemValue || "  -  ";

            renderUdfItemValue = (
                <div className="udf-disabled-item">
                    <AppIcon
                        ctrCls={"file-icon"}
                        iconCls={"icon-file"}
                        isNewIcon={true}
                    />
                    <div className="udf-field-value">{selectedValue}</div>
                    <div
                        className={"tooltip-content-wrapper"}
                        onMouseEnter={this.showTooltip}
                        onMouseLeave={this.hideTooltip}
                    >
                        {this.state.canShownToolTip ? (
                            <div
                                className={"tooltip-bubble"}
                                style={{
                                    top: this.state.tooltipPosition.top - 75,
                                    left: this.state.tooltipPosition.left - 18,
                                }}
                            >
                                <div className="tooltip-message">
                                    {S.getLocaleText("admin.userAdministration.contactCSForLicenseUpdateText")}
                                </div>
                            </div>
                        ) : (
                            ""
                        )}
                        <AppIcon iconCls="icon-info" ctrCls="info-icon" />
                    </div>
                </div>
            );
        } else {
            renderUdfItemValue = (
                <SelectControl
                    onChange={this.setUserLicense}
                    clearable={false}
                    searchable={false}
                    value={udfItem?.fieldValues?.[0]}
                    className={"dropdown"}
                    options={this.constructDropdownOptions(udfItem)}
                />
            );
        }

        const renderToast = (
            <div className="toast-container bottom-right">
                <div className="toast-message">
                    {S.getLocaleText("admin.userAdministration.userLicenseFirstTimeToast")}
                </div>
                <div className="close-btn-text" onClick={this.hideToast}>
                    {S.getLocaleText("common.okay")}
                </div>
            </div>
        );

        return (
            <div>
                <SkilltronUI.util.RequiredField
                    ctrCls={"half-width user-license-udf firstname-field"}
                    labelItem={udfItem.fieldName}
                >
                    {renderUdfItemValue}
                </SkilltronUI.util.RequiredField>
                {this.state.showToast && renderToast}
            </div>
        );
    };
}

export default UserLicenseField;
