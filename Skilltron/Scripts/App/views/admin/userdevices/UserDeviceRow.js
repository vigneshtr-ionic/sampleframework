/**
 * Created by ragu on 11-01-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserDeviceRow = React.createClass({
    propTypes: {
        userId: React.PropTypes.number.isRequired,
        restrictedDevices: React.PropTypes.array.isRequired,
        onDeviceAdded: React.PropTypes.func,
        onDeviceRemoved: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onDeviceAdded: Utils.emptyFn,
            onDeviceRemoved: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            newDeviceId: "",
            restrictionToDelete: 0,
            showDeleteConfirmation: false,
            isDeleteInProgress: false
        }
    },

    render: function () {
        var userDeviceList = [], allDevicesAssigned = true;
        this.props.restrictedDevices.forEach(function (restrictedDevice) {
            var toRender;
            if (this.state.restrictionToDelete == restrictedDevice.deviceRestrictionId) {
                if (this.state.showDeleteConfirmation) {
                    toRender = (
                        <SkilltronUI.util.LocalizedOverlay key={"row-conf-{0}".format(restrictedDevice.deviceRestrictionId)}
                                                           ctrCls="restriction-row list-item not-clickable">
                            <div className="delete-confirmation">
                                <div className="confirmation-text">{S.getLocaleText("common.areYouSure")}</div>
                                <AppButton buttonIconCls="icon-okay" buttonLabel="common.yesButton"
                                           clickHandler={this.deleteDevice}/>
                                <AppButton buttonIconCls="icon-close-delete" buttonLabel="common.noButton"
                                           buttonCls="negative-button" clickHandler={this.cancelDelete}/>
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>);
                } else if (this.state.isDeleteInProgress) {
                    var key = "device-{0}-delete-inprogress".format(restrictedDevice.deviceRestrictionId);
                    toRender = (
                        <div key={key} className="restriction-row list-item not-clickable">
                            <div className="device-id">{S.getLocaleText("admin.userDeviceManagement.removeDeviceInProgress")}</div>
                            <div className="loading-spinner"/>
                        </div>);
                }
            } else {
                var key = "device-{0}".format(restrictedDevice.deviceRestrictionId);
                toRender = (
                    <div key={key} className="restriction-row list-item not-clickable">
                        {
                            (restrictedDevice.deviceType || restrictedDevice.deviceId) ?
                                <div className="device-id name-indicator">{restrictedDevice.deviceType || restrictedDevice.deviceId}</div>:
                                <div className="device-id">({S.getLocaleText("admin.userDeviceManagement.autoAssignFirstLogin")})</div>
                        }
                        {
                        (restrictedDevice.deviceType || restrictedDevice.deviceId) ?
                        <AppButton buttonCls="remove-device-btn secondary-button" buttonIconCls="icon-trash"
                                   buttonData={restrictedDevice.deviceRestrictionId}
                                   disabled={this.state.showDeleteConfirmation || this.state.isDeleteInProgress}
                                   clickHandler={this.showDeleteConfirmation}/> :''
                        }
                    </div>);
            }
            userDeviceList.push(toRender);
            allDevicesAssigned = allDevicesAssigned && restrictedDevice.deviceId != null;
        }, this);

        if (allDevicesAssigned) {
            var addDeviceButtonkey = "add-device-{0}".format(this.props.userId);
            userDeviceList.push(<AppButton key={addDeviceButtonkey} buttonLabel={"admin.userDeviceManagement.addAnotherDevice"}
                                           buttonCls="add-new-device-btn cta-button" buttonIconCls="icon-add"
                                           clickHandler={this.addDeviceRow}/>);
        }

        return (
            <div className="user-restricted-devices">
                {userDeviceList}
            </div>);
    },

    addDeviceRow: function () {
        this.props.onDeviceAdded(this.props.userId);
    },

    deleteDevice: function () {
        this.setState({
            showDeleteConfirmation: false,
            isDeleteInProgress: true
        });

        var me = this;
        var deleteDeviceOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/userdevices/removeUserDeviceRestriction/{0}"
                .format(this.state.restrictionToDelete)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);

                var removedRestrictionEntry = {
                    deviceRestrictionId: me.state.restrictionToDelete,
                    userId: me.props.userId
                };

                me.setState({
                    isDeleteInProgress: false,
                    restrictionToDelete: 0
                }, function () {
                    me.props.onDeviceRemoved(removedRestrictionEntry);
                });
            }
        });
        deleteDeviceOperation.submitRequest();
    },

    cancelDelete: function () {
        this.setState({
            restrictionToDelete: 0,
            showDeleteConfirmation: false
        });
    },

    showDeleteConfirmation: function (e, deviceRestrictionId) {
        this.setState({
            restrictionToDelete: deviceRestrictionId,
            showDeleteConfirmation: true
        });
    }
});
