Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgramListing = React.createClass({
    propTypes: {
        programData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        editable: React.PropTypes.bool,
        onProgramDeletion: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            editable: false,
            onProgramDeletion: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            isDeleting: false
        };
    },

    render: function () {
        var editBtn = "", deleteBtn = "", analyticsBtn = "";
        if (this.props.editable) {
            editBtn = <AppButton buttonCls="program-edit-button" buttonIconCls="icon-edit"
                                 clickHandler={this.editProgram}/>;

            if (this.props.programData.skillCount === 0) {
                deleteBtn = <AppButton buttonCls="program-edit-button program-delete deletion-icon" buttonIconCls="icon-trash"
                                       clickHandler={this.showDeleteConfirmation}/>;
            }
        }
        if (!Skilltron.model.User.isLearner(this.props.userContext) && this.props.user.isK12Segment() && (this.props.programData.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU) && this.props.programData.skillCount>0) {
            analyticsBtn = <AppButton buttonCls="program-edit-button program-analytics-btn" buttonIconCls="icon-analytics"
                                      clickHandler={this.showAnalytics}/>;
        }

        var singularTerm = this.props.user.isK12Segment() ? S.getLocaleText("common.course") : S.getLocaleText("common.skill"),
            pluralTerm = this.props.user.isK12Segment() ? S.getLocaleText("common.courses") : S.getLocaleText("common.skills");

        var skillCountCaption = this.props.programData.skillCount === 1 ? singularTerm : pluralTerm;

        return (
            <li className="program-container translate-with-shadow-on-hover " onClick={this.navigateToProgram}>
                {deleteBtn}
                <SkilltronUI.util.SlickImage ctrCls="program-image" imageUrl={this.props.programData.getPosterImage()}/>
                <div className="program-header">
                    <div className="title-name">{this.props.programData.name.toUpperCase()}</div>
                </div>
                <div className="program-stats">
                    {editBtn}
                    {analyticsBtn}
                    <SkilltronUI.util.ScalarDisplay ctrCls="module-count" clsName="icon-modules"
                                                    displayValue={this.props.programData.skillCount}
                                                    caption={skillCountCaption}/>
                </div>
                {this.renderDeletionConfirmation()}
            </li>);
    },


    showAnalytics: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/programanalytics/{0}".format(this.props.programData.programId), false);
    },

    renderDeletionConfirmation: function () {
        var overlay = "";
        if (this.state.showDeleteConfirmation) {
            var overlayContent = (<div>
                <div className="module-prereqs-message-text">
                    {S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.topicDeletionConfirmation")
                        .format(this.props.programData.name)}
                </div>
                <div className={"buttons-container"}>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls={"secondary-button"}
                               buttonLabel="common.noButton"
                               clickHandler={this.hideDeleteConfirmation}/>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls={"action"} buttonLabel="common.yesButton"
                               clickHandler={this.deleteProgram}/>
                </div>
            </div>);
            if (this.state.isDeleting) {
                overlayContent = <div>
                    <div className="module-prereqs-message-text">{"Deleting..."}
                    </div>
                </div>;
            }
            overlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"prerequisite-message"}>
                    {overlayContent}
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return overlay;
    },

    deleteProgram: function (e) {
        e.stopPropagation();
        var me = this;
        me.setState({
            isDeleting: true
        }, function () {
            var deleteProgramOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/deleteEmptyProgram/{0}".format(this.props.programData.programId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    me.props.onProgramDeletion(me.props.programData);
                    me.setState({
                        isDeleting: false,
                        showDeleteConfirmation: false
                    });
                }
            });
            deleteProgramOperation.submitRequest();
        });
    },

    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: true
        });
    },

    hideDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false
        });
    },

    navigateToProgram: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(this.props.programData.programId);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
    },

    editProgram: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/programs/edit/" + this.props.programData.programId);
    }
});
