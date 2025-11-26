import {
    setRefreshProgram,
} from "../../redux/actions/program/ProgramActions";
import {connect} from "react-redux";
import {setRefreshSkill} from "../../redux/actions/skill/SkillActions";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

const CorporateTrainerProgramItem = React.createClass({
    propTypes: {
        programData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        editable: React.PropTypes.bool,
        onProgramDeletion: React.PropTypes.func,
        fromSearchView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            editable: false,
            onProgramDeletion: Utils.emptyFn,
            fromSearchView: false
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            optionsClicked: false,
            isDeleting: false,
            showOverlay: false
        };
    },

    render: function () {
        var loadingClass = "", onClickHandler = Utils.emptyFn;

        var skillsText;
        if (this.props.programData.skillCount === 0) {
            skillsText = S.getLocaleText("programsView.listing.noSkills");
        } else if (this.props.programData.skillCount === 1) {
            skillsText = "{0} {1}".format(this.props.programData.skillCount, S.getLocaleText("common.skill"));
        } else {
            skillsText = "{0} {1}".format(this.props.programData.skillCount, S.getLocaleText("common.skills"));
        }

        var expandedOptions = this.getExpandedOptions();
        var programImage = this.props.programData.getPosterImage() || Skilltron.model.Program.getDefaultProgramPlaceHolderImage();
        if (this.props.programData.isAccessible) {
            onClickHandler = this.navigateToProgram;
        }

        return (
            <div
                className={"new-corp-prog-item-container new-trainer-listing corp-trainer-listing {0}".format(!this.props.programData.isAccessible ? "read-only-item-container" : "")}
                onClick={onClickHandler}>
                <div className="img-container">
                    <SkilltronUI.util.SlickImage ctrCls={"new-program-image corp-image-holder {0}".format(loadingClass)}
                                                 imageUrl={programImage}/>
                    <div className="gradient-container"/>
                    <div className="program-desc corp-desc">
                        {this.props.programData.programCategoryName ?
                            <SkilltronUI.util.AppTag ctrCls="program-type type-tag"
                                                     title={this.props.programData.programCategoryName}/> : ""}
                    </div>
                </div>
                <div className="program-content-container corp-content-container">
                    <div className="program-content corp-content-section">
                        <div className={"program-title-container corp-title-container {0}".format(loadingClass)}
                             title={this.props.programData.name}>
                            {this.props.programData.name}
                        </div>
                        {this.props.programData.isAccessible && this.props.editable ?
                            <div className="options-button-container corp-options-button-container"
                                 onClick={this.expandOptions} onBlur={this.collapseOptions}
                                 tabIndex={0}>
                                <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more"
                                         tabIndex={0}/>
                                {this.state.optionsClicked ? expandedOptions : ""}
                            </div>
                            : ""}
                    </div>
                    <div className="skill-count-container corp-count-container">
                        <AppIcon iconCls={"corp-skills-icon-18"} ctrCls={"badge-icon show-loading-placeholder"}
                                 isNewIcon={true}/>
                        <div className={"skill-count corp-count-text {0}".format(loadingClass)}>{skillsText}</div>
                    </div>

                </div>

                {this.state.showOverlay ?
                    <div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                        <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                            {this.state.showDeleteConfirmation ? this.renderNewDeleteConfirmation() : ""}
                        </SkilltronUI.util.LocalizedOverlay>
                    </div>
                    : ""}
                {this.renderReadOnlyOverlay()}
            </div>);
    },

    renderReadOnlyOverlay: function () {
        var toRender = "";
        if (!this.props.fromSearchView && !this.props.programData.isAccessible) {
            toRender = (
                <div className="read-only-overlay">
                    <div className="overlay-content">{S.getLocaleText("trainerView.listing.readOnlyText")}</div>
                </div>
            )
        }
        return toRender;
    },

    expandOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked: !this.state.optionsClicked,
            showOverlay: !this.state.showOverlay
        })
    },

    collapseOptions: function (e) {
        e.stopPropagation();

        this.setState(function (prevState, props) {
            if (prevState.optionsClicked) {
                return ({
                    optionsClicked: false,
                    showOverlay: false
                })
            }
        })
    },

    renderNewDeleteConfirmation: function () {
        return (<SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.delete")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 onSubmit={this.deleteProgram}
                                                                 onCancel={this.hideDeleteConfirmation}
                                                                 messageText={S.getLocaleText("programsView.listing.wantToDeleteProgram")}/>);
    },

    getExpandedOptions: function () {
        var optionsList = [];

        if (this.props.editable) {
            optionsList.push(<li key="1" className="option-item list-group-item"
                                 onClick={this.editProgram}>{S.getLocaleText("common.edit")}</li>);

            if (this.props.programData.skillCount === 0) {
                optionsList.push(<li key="2" className="option-item list-group-item"
                                     onClick={this.showDeleteConfirmation}>{S.getLocaleText("common.delete")}</li>);
            }
        }

        return (
            <ul className={"options-list list-group"}>
                {optionsList}
            </ul>
        )
    },

    navigateToProgram: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.props.setRefreshProgram({refreshProgram: false});
        this.props.setRefreshSkill({refreshSkill: true});
        e.nativeEvent.stopImmediatePropagation();
        var landingUrl = this.props.user.getProgramLandingPageUrl(this.props.programData.programId);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
    },

    editProgram: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/programs/edit/" + this.props.programData.programId);
    },

    showDeleteConfirmation: function (e) {
        e.stopPropagation();
        this.collapseOptions(e);
        this.setState({
            showDeleteConfirmation: true,
            showOverlay: true
        });
    },

    hideDeleteConfirmation: function (e) {
        e.nativeEvent.stopImmediatePropagation();
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false,
            showOverlay: false
        });
    },


    preventClick: function (e) {
        e.preventDefault();
        e.stopPropagation();
    },

    deleteProgram: function (e) {
        e.stopPropagation();
        this.collapseOptions(e);
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask();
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
                        showDeleteConfirmation: false,
                        showOverlay: false
                    });
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.props.setRefreshProgram({refreshProgram: true});
                }
            });
            deleteProgramOperation.submitRequest();
        });
    }
});


const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data))
})

SkilltronUI.view.programs.CorporateTrainerProgramItem = connect(null, mapDispatchToProps)(CorporateTrainerProgramItem);
