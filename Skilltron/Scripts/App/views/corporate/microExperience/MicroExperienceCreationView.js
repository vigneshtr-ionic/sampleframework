import React, {Component, PropTypes} from "react";
import {connect} from "react-redux";
import {setRefreshMicroExperiences} from "../../../redux/actions/microExperience/MicroExperienceActions";
import MicroExperienceExternalPageView from "./MicroExperienceExternalPageView";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "../../../model/microExperience/MicroExperiencePostMessageType";

class MicroExperienceCreationView extends Component {
    constructor(props) {
        super(props);

        this.state = {
            ojtName: "",
            ojtDescription: "",
            ojtImageUrl: "",
            imageRecommendationText: "",
            isLoading: props.isEdit,
            openIframe: false,
            ojtId: props.id,
            status: 0,
            ojtDetails: null,
            ojtImageId: null,
        }

        this.resumableRef = null;
        this.navBackRef = null;
    }

    componentDidMount() {
        if (this.props.isEdit) {
            this.getOjtDetails();
        }
    }

    getOjtDetails = () => {
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(`/${this.props.id}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: response => {
                const ojtDetails = JSON.parse(response);
                const {name, description, sharedImageUrl, status} = ojtDetails;
                this.setState({
                    ojtName: name,
                    ojtDescription: description,
                    ojtImageUrl: sharedImageUrl,
                    isLoading: false,
                    status: status,
                    ojtDetails: ojtDetails
                }, () => this.getRecommendationImages())
            }
        }).submitRequest();
    }

    showLoader = () => {
        const text = S.getLocaleText("microExperiences.ojtCreationInProgress")
        Skilltron.app.AppHelper.showLoadingMask({text});
    }

    uploadFile = () => {
        this.showLoader();
        const {ojtImageUrl} = this.state;
        const imageFile = Skilltron.app.SimpleFileHelper.convertDataURLToFile(ojtImageUrl);
        this.resumableRef.addFile(imageFile);
    };

    refreshMicroExperienceList = () => {
        this.props.setRefreshMicroExperiences({
            refreshMicroExperience: true
        })
    };

    createOrUpdateOjt = (uploadedResponse) => {
        const {url} = uploadedResponse;
        const {
            ojtName,
            ojtDescription,
            status,
            ojtDetails
        } = this.state;
        const {isEdit, id, fromExternalPageView} = this.props;
        const ojt = new Skilltron.model.Ojt({
            ...ojtDetails,
            name: ojtName,
            description: ojtDescription,
            imageUrl: url,
            id: parseInt(id),
            status
        })
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(""),
            callType: isEdit ? Heuristix.AjaxCaller.MethodTypes.PUT : Heuristix.AjaxCaller.MethodTypes.POST,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            parameterString: JSON.stringify(ojt),
            callback: response => {
                this.refreshMicroExperienceList();
                if (!isEdit || fromExternalPageView) {
                    this.setState({
                        ojtId: fromExternalPageView ? id : response
                    }, this.openIframe)
                } else {
                    this.navigateToMicroExperienceView();
                }
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        }).submitRequest();
        this.state.ojtImageId !== null && Skilltron.app.ImageServiceHelper.updateUnsplashImageTracker(this.state.ojtImageId);
    }

    onChangeOjtName = (name) => {
        this.setState({
            ojtName: name
        });
    }

    onChangeDescription = (description) => {
        this.setState({
            ojtDescription: description
        });
    }

    onChangeOjtImage = (imageUrl, imageId = null) => {
        this.setState({
            ojtImageUrl: imageUrl,
            ojtImageId: imageId
        });
    }

    openIframe = () => {
        this.setState({
            openIframe: true
        })
    }

    closeIframe = (callback = Utils.emptyFn) => {
        this.setState({
            openIframe: false
        }, callback)
    }

    navigateToMicroExperienceView = () => {
        Skilltron.app.AppHelper.navigateToUrl(`/t/trainerprogramsview/${Skilltron.app.AppHelper.TrainerTabs.MICRO_EXPERIENCES}`)
    }

    getRecommendationImages = () => {
        this.setState({
            imageRecommendationText: this.state.ojtName
        })
    }

    onBack = () => {
        const {fromExternalPageView} = this.props;
        if (fromExternalPageView === "true") {
            this.openIframe()
        } else {
            this.navBackRef.goBack();
        }
    }

    renderHeader = () => {
        return <div className={"full-screen-header"}>
            <SkilltronUI.util.BackNavigationControl
                ctrCls={"close-icon init-poisitioned-backbtn"}
                onBack={this.onBack}/>
            <div
                className={"header-title micro-experience-selection-header-title"}>
                {S.getLocaleText("microExperiences.creation")}
            </div>
        </div>
    }

    renderNameField = () => {
        const {ojtName} = this.state
        return (
            <div
                className={"required-field full-width"}>
                <SkilltronUI.util.ExpandingTextArea
                    rows="1"
                    placeholder={S.getLocaleText("microExperiences.ojtNamePlaceholder")}
                    ctrCls="input-item"
                    onChange={this.onChangeOjtName}
                    labelItem={S.getLocaleText("microExperiences.ojtNameTitle")}
                    onBlur={this.getRecommendationImages}
                    isRequired={true}
                    value={ojtName}
                    focused={true}/>
            </div>
        )
    }

    renderDescriptionField = () => {
        const {ojtDescription} = this.state
        return (
            <div className="input-item">
                <SkilltronUI.util.ExpandingTextArea
                    rows="3"
                    labelItem={S.getLocaleText("microExperiences.ojtDescriptionTitle")}
                    placeholder={S.getLocaleText("microExperiences.ojtDescriptionPlaceholder")}
                    ctrCls="input-item description"
                    isRequired={true}
                    onChange={this.onChangeDescription}
                    value={ojtDescription}/>
            </div>
        )
    }

    renderImageSelectionAndCropper = () => {
        const {ojtImageUrl, imageRecommendationText} = this.state
        return (
            <SkilltronUI.util.RequiredField
                ctrCls="input-item"
                labelItem={S.getLocaleText("programsView.creation.programImageField")}>
                <SkilltronUI.util.ImageSelectorAndCropper
                    defaultImageUrl={ojtImageUrl}
                    label={S.getLocaleText("microExperiences.ojtImageFieldPlaceHolder")}
                    allowedAspectRatio={1}
                    onReady={this.onChangeOjtImage}
                    includeRecommendations={true}
                    defaultImages={Skilltron.model.CorpStockImages.Programs}
                    textForRecommendations={imageRecommendationText}
                    autoCropArea={1}
                    onSelectionCancelled={() => this.onChangeOjtImage("")}
                    onImageError={() => this.onChangeOjtImage("")}/>
            </SkilltronUI.util.RequiredField>
        )
    }

    renderFooter = () => {
        const {
            ojtName,
            ojtDescription,
            ojtImageUrl
        } = this.state;
        const {isEdit} = this.props;
        const canCreate = ojtName.trim() !== "" && ojtDescription.trim() !== "" && ojtImageUrl.trim() !== "" && !ojtImageUrl.startsWith("http")
        return (
            <div className="button-container program-creation text-center">
                <SkilltronUI.util.BackNavigationControl
                    ref={ref => this.navBackRef = ref}
                    ctrCls={"secondary-button"}
                    displayLabel={"common.cancelButton"}
                    displayType={Skilltron.model.BackNavDisplayType.BUTTON}/>
                <AppButton
                    buttonLabel={isEdit ? "common.saveButton" : "common.saveAndContinue"}
                    buttonCls="action text-uppercase"
                    buttonIconCls={"icon-add"}
                    clickHandler={this.uploadFile}
                    disabled={!canCreate}/>
            </div>
        )
    }

    renderResumableJs = () => {
        return (
            <SkilltronUI.util.ResumableJS
                ref={(ref) => {
                    this.resumableRef = ref
                }}
                onUploadComplete={this.createOrUpdateOjt}
                contextType={Skilltron.model.FileProcessing.FileContextTypes.OJT_CREATION}/>
        )
    }

    renderFetchingView = () => {
        return (
            <SkilltronUI.util.EmptyDataView
                ctrCls={`programs-empty-view ${this.props.ctrCls}`}
                iconCls={"icon-skill-loading"}
                displayMsg={S.getLocaleText("microExperiences.fetchingInProgressForEdit")}/>);
    }

    renderExternalPageView = () => {
        const {openIframe, ojtId} = this.state;
        const {user, userContext} = this.props;
        if (openIframe) {
            return (
                <MicroExperienceExternalPageView
                    user={user}
                    userContext={userContext}
                    initialPostMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_CREATION}
                    postMessage={{isCreatedByMe: true, ojt: {ojtId}}}
                    onCloseIframe={(isEdit = false) => this.closeIframe(isEdit ? Utils.emptyFn : this.navigateToMicroExperienceView)}
                />
            )
        }
    }

    render() {
        const {isLoading} = this.state;
        if (isLoading) {
            return this.renderFetchingView()
        }
        return (
            <div
                className={`app-form-container row v-span-viewport-below-top-bar ${this.props.ctrCls}`}>
                {this.renderHeader()}
                <div className={"data-input-form programs-details-input-form micro-experience-creation-container"}>
                    <Scrollbars>
                        <div
                            className={"col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6"}>
                            <div
                                className={"text-center form-heading top-heading"}>
                                {S.getLocaleText("microExperiences.ojtCreationTitle")}
                            </div>
                            {this.renderNameField()}
                            {this.renderDescriptionField()}
                            {this.renderImageSelectionAndCropper()}
                        </div>
                    </Scrollbars>
                </div>
                {this.renderFooter()}
                {this.renderResumableJs()}
                {this.renderExternalPageView()}
            </div>
        )
    }
}

MicroExperienceCreationView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    id: PropTypes.number,
    isEdit: PropTypes.bool,
    fromExternalPageView: PropTypes.bool
}

MicroExperienceCreationView.defaultProps = {
    ctrCls: "",
    id: 0,
    isEdit: false,
    fromExternalPageView: false
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshMicroExperiences: (data) => dispatch(setRefreshMicroExperiences(data))
})

export default connect(null, mapDispatchToProps)(MicroExperienceCreationView);
