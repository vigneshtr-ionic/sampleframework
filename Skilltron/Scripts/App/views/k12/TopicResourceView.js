Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TopicResourceView = React.createClass({

    propTypes: {
        resourceItem: React.PropTypes.object.isRequired,
        onDelete: React.PropTypes.func,
        isEditable: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onDelete: Utils.emptyFn,
            isEditable: false
        };
    },

    getInitialState: function () {
        return {
            resourceName: this.props.resourceItem.resourceName,
            isDeleteConfirmationShown: false,
            viewState: 0 // 0 preview State, 1 options enabled, 2 edit mode enabled
        };
    },

    render: function () {
        var objectiveTitle = "", buttonContainer = "";
        if (this.state.viewState !== 2) {
            objectiveTitle = (<div className="summary-text">{this.props.resourceItem.resourceName}</div>);
        } else {
            objectiveTitle = (
                <div className="add-objective-view topic-objective-edit-mode">
                    <SkilltronUI.util.ExpandingTextArea
                        value={this.props.resourceItem.resourceName}
                        onChange={this.textChange}
                        focused={true}/>
                    <SkilltronUI.util.ExpandingTextArea
                        value={this.props.resourceItem.resourceValue}
                        onChange={this.resourceTextChange}
                        focused={true}/>
                    <AppButton buttonIconCls="icon-correct" clickHandler={this.triggerOkay}/>
                    <AppButton buttonIconCls="icon-wrong" clickHandler={this.triggerCancellation}/>
                </div>
            );
        }
        if (this.state.viewState === 1) {
            buttonContainer = (
                <div className="button-container">
                    <AppButton buttonIconCls="icon-view2" clickHandler={this.viewResource}/>
                    {
                        (this.props.isEditable) &&
                        <div>
                            <AppButton buttonIconCls="icon-edit" clickHandler={this.editResource}/>
                            <AppButton buttonIconCls="icon-trash" clickHandler={this.displayDeletePopup}/>
                        </div>
                    }
                </div>
            );
        }
        var ctrCls = "objective-item clickable {0}".format(this.state.viewState === 1 ? "options-enabled" : "");
        return (
            <li>
                <div onClick={this.toggleOptions} className={ctrCls}>
                    {objectiveTitle}
                    {buttonContainer}
                    {this.displayDeleteConfirmation()}
                </div>
            </li>
        )
    },

    viewResource: function () {
        var iOSCls = "", isFileUrl,
            supportedFileExtensions = Skilltron.model.FileProcessing.SupportedImageExtensions.concat(Skilltron.model.FileProcessing.SupportedDocumentFileExtensions);
        isFileUrl = supportedFileExtensions.contains(Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(this.props.resourceItem.resourceValue).toLowerCase());
        if (Skilltron.app.NativeAppHelper.isiOSApp() && isFileUrl) {
            if(Skilltron.app.NativeAppHelper.isiOS11()) {
                Skilltron.app.NativeAppHelper.downloadResourceContent(this.props.resourceItem.resourceValue);
            }
            else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: "This functionality is not available on your version..!"
                });
            }
        }
        else {
            if (Heuristix.support.os.ios) {
                iOSCls = "ios-resource-frame";
            }
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"live-class-alert-overlay contact-us-section " + iOSCls}>
                        <AppButton buttonCls="close-alert-button floating-action-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={function () {
                                       Skilltron.app.AppHelper.hideUserAlert();
                                   }}/>
                        <div className="user-alert full-height">
                            <iframe src={this.props.resourceItem.resourceValue} className="contact-us-iframe"/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
    },

    displayDeletePopup: function (e) {
        e.stopPropagation();
        this.setState({isDeleteConfirmationShown: true});
    },
    toggleOptions: function () {
        var updatedViewState = (this.state.viewState === 1) ? 0 : 1
        this.setState({viewState: updatedViewState});
    },
    editResource: function (e) {
        e.stopPropagation();
        this.setState({
            viewState: 2,
            resourceName: this.props.resourceItem.resourceName,
            resourceValue: this.props.resourceItem.resourceValue
        });
    },

    textChange: function (userInput) {
        this.setState({resourceName: userInput});
    },
    resourceTextChange: function (userInput) {
        this.setState({resourceValue: userInput});
    },
    triggerOkay: function (e) {
        e.stopPropagation();
        if (this.state.resourceName === "" || this.state.resourceValue === "" || (this.state.resourceName === this.props.resourceItem.resourceName && this.state.resourceValue === this.props.resourceItem.resourceValue)) {
            this.triggerCancellation();
            return;
        }
        var resourceObject = {
            resourceId: this.props.resourceItem.resourceId,
            resourceDescription: JSON.stringify({
                resourceName: this.state.resourceName,
                resourceValue: this.state.resourceValue
            })
        };
        Skilltron.app.AppHelper.showLoadingMask({text: "Updating your Resource..."});
        var me = this;
        var updateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/editTopicResource"),
            parameterString: JSON.stringify(resourceObject),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.resourceItem.updateResourceDescription(resourceObject.resourceDescription);
                me.triggerCancellation();
            }
        });
        updateOperation.submitRequest();

    },
    triggerCancellation: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({viewState: 0});
    },
    deleteResource: function () {
        this.setState({isDeleteConfirmationShown: false});
        Skilltron.app.AppHelper.showLoadingMask({text: "Deleting your Resource..."});
        var me = this;
        var deleteOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/deleteTopicResource/{0}".format(this.props.resourceItem.resourceId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onDelete(me.props.resourceItem);
            }
        });
        deleteOperation.submitRequest();
    },


    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.isDeleteConfirmationShown) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("common.areYouSure")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteResource}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },
    cancelDeletion: function (e) {
        e.stopPropagation();
        this.setState({isDeleteConfirmationShown: false});
    }

});
