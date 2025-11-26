import React, {Component, PropTypes} from "react";
import {connect} from "react-redux";
import {setRefreshMicroExperiences} from "../../../redux/actions/microExperience/MicroExperienceActions";
import MicroExperienceExternalPageView from "./MicroExperienceExternalPageView";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "../../../model/microExperience/MicroExperiencePostMessageType";
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";

class MicroExperienceItem extends Component {
    constructor(props) {
        super(props);

        this.state = {
            isMenuOpen: false,
            showDeleteConfirmation: false,
            showDeleteLoader: false,
            openIframe: false
        }
        this.isCreatedByOthers = props.microExperience.isCreatedByOthers(props.user)
        this.ojtWebRef = null;
    }

    preventClick = (e) => {
        e.preventDefault();
        e.stopPropagation();
    }

    deleteMicroExperience = () => {
        const {ojtId} = this.props.microExperience;
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(`/${ojtId}`),
            callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: response => {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.refreshMicroExperienceList();
            }
        }).submitRequest();
    }

    refreshMicroExperienceList = () => {
        this.props.setRefreshMicroExperiences({
            refreshMicroExperience: true
        })
    };

    showDeleteLoader = (e) => {
        this.hideDeleteConfirmation(e);
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("microExperiences.deletingMicroExperience")});
        this.deleteMicroExperience();
    }

    navigateToMicroExperience = (e) => {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            openIframe: true
        }, ()=>{
            Skilltron.app.AppHelper.replaceUrl(`/t/trainerprogramsview/microExperiences/${this.props.microExperience.ojtId}`, true)
        })
    }

    closeMicroExperience = (callback = Utils.emptyFn) => {
        this.setState({
            openIframe: false
        }, ()=>{
            Skilltron.app.AppHelper.replaceUrl("/t/trainerprogramsview/microExperiences", true);
            callback();
        })
    }

    openOptionsMenu = (e) => {
        e.stopPropagation();
        this.setState({
            isMenuOpen: true
        })
    }

    closeOptionsMenu = (e) => {
        e.stopPropagation();
        this.setState({
            isMenuOpen: false
        })
    }

    showDeleteConfirmation = (e) => {
        e.stopPropagation();
        this.closeOptionsMenu(e);
        this.setState({
            showDeleteConfirmation: true,
        });
    }

    hideDeleteConfirmation = (e) => {
        e.nativeEvent.stopImmediatePropagation();
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false
        });
    }

    navigateToMicroExperienceEditScreen = (ojtId) => {
        Skilltron.app.AppHelper.navigateToUrl(`/t/microExperiences/edit/${ojtId}/false`)
    }

    editMicroExperience = (e) => {
        e.stopPropagation();
        const {ojtId} = this.props.microExperience;
        this.navigateToMicroExperienceEditScreen(ojtId, false)
    };

    preventClick = (e) => {
        e.preventDefault();
        e.stopPropagation();
    };
    renderDeleteConfirmationModal = () => {
        return (
            <SkilltronUI.util.CorporateUserConfirmationAlert
                ctrCls={"new-delete-box delete-confirm-box"}
                displayNoButton={true}
                yesButtonText={S.getLocaleText("common.delete")}
                noButtonText={S.getLocaleText("common.cancelButton")}
                onSubmit={this.showDeleteLoader}
                onCancel={this.hideDeleteConfirmation}
                messageText={S.getLocaleText("microExperiences.deleteConfirmation")}/>
        )
    }

    renderModalOverlay = () => {
        const {isMenuOpen, showDeleteConfirmation} = this.state;
        if (showDeleteConfirmation || isMenuOpen) {
            return (
                <div className="overlay-container" onClick={this.preventClick} onBlur={this.preventClick}>
                    <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                        {showDeleteConfirmation && this.renderDeleteConfirmationModal()}
                    </SkilltronUI.util.LocalizedOverlay>
                </div>
            )
        }
    }

    renderOptionsMenu = () => {
        const {isMenuOpen} = this.state;
        if (isMenuOpen) {
            return (
                <ul className={"options-list list-group"}>
                    <li key="1"
                        className="option-item list-group-item"
                        onClick={this.editMicroExperience}>
                        {S.getLocaleText("common.edit")}
                    </li>
                    <li key="2"
                        className="option-item list-group-item"
                        onClick={this.showDeleteConfirmation}>
                        {S.getLocaleText("common.delete")}
                    </li>
                    <li key="3"
                        className="option-item list-group-item"
                        onClick={this.cloneMicroExperience}>
                        {S.getLocaleText("skillDetailedView.listing.cloneText")}
                    </li>
                </ul>
            )
        }
    }

    renderOptionIcon = () => {
        if (!this.isCreatedByOthers) {
            return (
                <div className="options-button-container corp-options-button-container"
                     onClick={this.openOptionsMenu}
                     onBlur={this.closeOptionsMenu}
                     tabIndex={0}>
                    <AppIcon
                        ctrCls="three-dots-icon corp-three-dots-icon"
                        iconCls="icon-more"
                        tabIndex={0}/>
                    {this.renderOptionsMenu()}
                </div>
            )
        }
    }

    renderStatusTag = () => {
        if (!this.props.microExperience.isPublished()) {
            return (
                <div className={"micro-experience-status-tag"}>
                   {this.props.microExperience.isCloning() ? S.getLocaleText("common.cloning") :S.getLocaleText("common.draft")}
                </div>
                )
            }
        }

    renderImage = () => {
        const {image} = this.props.microExperience;
        return (
            <div className="img-container">
                { this.props.microExperience.isCloning() && (
                    <div className="clone-overlay">
                        {S.getLocaleText("microExperiences.ojtCloningMessage")}
                    </div>
                )}
                <SkilltronUI.util.SlickImage
                    ctrCls={"new-program-image corp-image-holder"}
                    imageUrl={image}/>
                <div className="gradient-container"/>
                {this.renderStatusTag()}
            </div>
        )
    }

    renderDetails = () => {
        const {name} = this.props.microExperience;
        return (
            <div className="program-content-container corp-content-container">
                <div className="program-content corp-content-section">
                    <div className={"program-title-container corp-title-container"}>
                        {name}
                    </div>
                    {this.renderOptionIcon()}
                </div>
            </div>
        )
    }

    renderTypeTag = () => {
        return <div className={"module-type-container eq-height-div"}>
            <SkilltronUI.util.AppTag
                ctrCls={"module-type type-tag micro-experience-type-tag"}
                title={S.getLocaleText("microExperiences.supervisedOjt")}/>
        </div>
    }

    renderExternalPageView = () => {
        const {openIframe} = this.state;
        const {user, userContext, microExperience} = this.props;
        const isCreatedByMe = microExperience.createdBy === this.props.user.userId
        if (openIframe) {
            return (
                <MicroExperienceExternalPageView
                    user={user}
                    userContext={userContext}
                    initialPostMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_CREATION}
                    postMessage={{isCreatedByMe, ojt: microExperience}}
                    onCloseIframe={this.closeMicroExperience}
                />
            )
        }
    }

    cloneMicroExperience = (e) => {
        // api call
        this.closeOptionsMenu(e);
        const {ojtId} = this.props.microExperience;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("microExperiences.cloningMicroExperience")
        });
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(`/${ojtId}/clone`),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: response => {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.showCloningInProgressPopup();
            }
        }).submitRequest();
    }

    onCloseCloningProgressPopup=()=>{
        Skilltron.app.AppHelper.hideUserAlert();
        this.refreshMicroExperienceList();
        }

    showCloningInProgressPopup = () => {
        const {name} = this.props.microExperience;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"user-alert-overlay ojt-cloning-overlay"}>
                    <CorporateUserConfirmationAlertV2
                        ctrCls={"ojt-cloning-popup"}
                        headerText={S.getLocaleText("microExperiences.ojtCloningInProgress")}
                        yesButtonText={"common.okay"}
                        displayNoButton={false}
                        onSubmit={this.onCloseCloningProgressPopup}
                        messageText={S.getLocaleText("microExperiences.cloningOjt").format(name)}
                        toIncludeCloseButton={false}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        }) 
    }

    render() {
        const isCloning = this.props.microExperience.isCloning();
        const cloningProgressClass = isCloning ? "cloning-in-progress" : "";
        return (
            <div
                className={`micro-experience-item new-corp-prog-item-container new-trainer-listing corp-trainer-listing ${cloningProgressClass}`}
                onClick={ isCloning ? Utils.emptyFn : this.navigateToMicroExperience}>
                {this.renderImage()}
                {this.renderDetails()}
                {this.renderTypeTag()}
                {this.renderModalOverlay()}
                {this.renderExternalPageView()}
            </div>
        )
    }
}

MicroExperienceItem.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    microExperience: PropTypes.object.isRequired
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshMicroExperiences: (data) => dispatch(setRefreshMicroExperiences(data)),
})

export default connect(null, mapDispatchToProps)(MicroExperienceItem);
