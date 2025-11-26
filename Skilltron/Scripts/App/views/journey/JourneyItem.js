Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object,
        onEdit: React.PropTypes.func,
        onClick: React.PropTypes.func,
        userContext: React.PropTypes.number,
        getOptionsList: React.PropTypes.func,
        isLoading: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onEdit: Utils.emptyFn,
            getOptionsList: Utils.emptyFn,
            isLoading: true
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            optionsClicked: false,
            isDeleteInProgress: false
        }
    },

    render: function(){
        if (this.props.isLoading) {
            toRender = this.renderJourneyItemWithImage();
        } else {
            toRender = this.renderBothWithTransitionOnHover();
        }
        return toRender;
    },

    renderBothWithTransitionOnHover: function(){

        return <div className="corp-journey-transition-container " onBlur={""}
                 onClick={this.openJourneyItem} tabIndex={0}>
                <div className="flip-card-inner">
                    {this.renderJourneyItemWithDescription()}
                    {this.renderJourneyItemWithImage()}
                </div>
            </div>
    },

    renderJourneyItemWithDescription: function(){
        var journeyItem = this.props.journeyData;
        var moduleText = !journeyItem.isAdaptiveJourney() ? "{0} {1}".format(journeyItem.moduleCount, (journeyItem.moduleCount === 1) ? S.getLocaleText("common.element") : S.getLocaleText("common.elements")) : "";
        var journeyUserCls = !journeyItem.isAdaptiveJourney() ? "" : "adaptive-users";
        var learnerText = "{0} {1}".format(journeyItem.usersCount, (journeyItem.usersCount === 1) ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners"));

        return <div className="flip-card-back ">
                    <div className="journey-card-details">
                        <div className={"journey-name {0}".format(!journeyItem.isPublished || journeyItem.isAdaptiveJourney() ? "" : "include-copy-link")} title={journeyItem.name}>
                            {journeyItem.name}
                        </div>
                        <div className={"journey-detail"}>
                            <div className={"journey-modules "}>{moduleText}</div>
                            <div className={"journey-users {0}".format(journeyUserCls)}>{learnerText}</div>
                            {!journeyItem.isAdaptiveJourney() ? <div
                                className={"journey-duration "}>
                                {Date.formatToHumanizedText(journeyItem.durationDays * 24 * 60 * 60)}</div> : ""}
                        </div>
                    </div>
                    <div className="additional-options">
                        {!journeyItem.isPublished || journeyItem.isAdaptiveJourney() ? "" 
                                :<SkilltronUI.util.CopyToClipBoard sharableLinkUrl = {Skilltron.app.AppHelper.getServerUrl("api/myJourney/getSharableLinkForJourney/{0}".format(this.props.journeyData.journeyId))}/>}
                        {this.renderOptions()}
                    </div>
                </div>
    },

    renderOptions: function () {

        var expandedOptions = this.props.getOptionsList(this.props.journeyData);
        return expandedOptions && expandedOptions.props.children.length > 0 ? (
            <div className="options-button-container corp-options-button-container"
                    onClick={this.expandOptions}
                    onBlur={this.collapseOptions}
                    tabIndex={0}>
                <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more" tabIndex={0}/>
                {this.state.optionsClicked ? expandedOptions : ""}
            </div>
        ) : "";

    },

    expandOptions: function(e){
        e.stopPropagation();
        this.setState({
            optionsClicked: !this.state.optionsClicked
        })
    },

    collapseOptions: function (e) {
        e.stopPropagation();
        this.setState(function (prevState, props) {
            if (prevState.optionsClicked) {
                return ({
                    optionsClicked: false
                })
            }
        })


    },

    renderJourneyItemWithImage: function () {
        var journeyItem = this.props.journeyData;
        var journeyStatus = journeyItem.isPublished ? "" : S.getLocaleText("common.draft"),
            journeyStatusCls = journeyItem.isPublished ? " invisible" : "",
            journeyUserCls = !journeyItem.isAdaptiveJourney() ? "" : "adaptive-users";
        var loadingAnimCls = this.props.isLoading ? " show-loading-animation" : "";

        var moduleText = !journeyItem.isAdaptiveJourney() ? "{0} {1}".format(journeyItem.moduleCount, (journeyItem.moduleCount === 1) ? S.getLocaleText("common.element") : S.getLocaleText("common.elements")) : "";
        var learnerText = "{0} {1}".format(journeyItem.usersCount, (journeyItem.usersCount === 1) ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners"));

        return (<div className="col-xs-2 journey-item flip-card-front "
                    key={journeyItem.journeyId} onClick={this.openJourneyItem}>
            {this.renderJourneyTitleAndImages(journeyItem)}
            <div className={"journey-detail"}>
                {this.props.isLoading ? "" :
                    <SkilltronUI.util.AppTag ctrCls={"journey-status {0}".format(loadingAnimCls + journeyStatusCls)}
                                             title={journeyStatus}/>}
                <div
                    className={"journey-modules {0}".format(loadingAnimCls)}>{moduleText}</div>
                {!journeyItem.isAdaptiveJourney() ? "" :
                    <SkilltronUI.util.AppTag ctrCls={"journey-tag "} title={S.getLocaleText("skillDetailedView.journey.personalised")}/>}
                <div
                    className={"journey-users {0} {1}".format(loadingAnimCls,journeyUserCls)}>{learnerText}</div>
                {!journeyItem.isAdaptiveJourney() ? <div
                    className={"journey-duration {0}".format(loadingAnimCls)}>
                    {Date.formatToHumanizedText(journeyItem.durationDays * 24 * 60 * 60)}</div> : ""}
            </div>
        </div>);
    },

    renderJourneyTitleAndImages: function (journeyItem) {
        var loadingClass = this.props.isLoading ? " show-loading-animation" : "";
        var imagesCtr = "", ctrCls = "";
        if (journeyItem.journeyModuleImages.length > 0) {
            ctrCls += " with-module-images";
            var images = journeyItem.journeyModuleImages.slice(0, 4);
            imagesCtr = <div className={"journey-module-images-ctr"}>
                {images.map(function(journeyImage, i) {
                    var imageUrl = journeyImage.moduleImageUrl;
                    if (!imageUrl) {
                        imageUrl = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (type) {
                            return type.moduleType === journeyImage.moduleType;
                        }).defaultImagePlaceHolder;
                    } else {
                        imageUrl = Skilltron.app.SimpleFileHelper.getThumbnailUrl(imageUrl, journeyImage?.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC || journeyImage?.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.OJT);
                    }
                    var imageCss = "image-{0}-of-{1}".format(i + 1, images.length);
                    return (<SkilltronUI.util.SlickImage ctrCls={"journey-module-image {0} {1}".format(loadingClass, imageCss)}
                                                         imageUrl={imageUrl} key={i}/>);
                })}
            </div>;
        } else {
            ctrCls += " with-module-images";
            imagesCtr = <div className={"journey-module-images-ctr"}>
                {this.props.isLoading ? <div className={"journey-module-image image-1-of-1 {0} ".format(loadingClass)}></div> :
                <SkilltronUI.util.SlickImage ctrCls={"journey-module-image image-1-of-1"}
                                             imageUrl={"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/EmptyJourneyPoster.png"} key={0}/>}
            </div>

        }
        var toRender = (
            <div className={"journey-title {0}".format(ctrCls)}>
                {imagesCtr}
                {!this.props.isLoading && this.renderReadOnlyOverlay()}
                <div className={"journey-name " + loadingClass} title={journeyItem.name}>
                    {journeyItem.name}
                </div>
            </div>
        );
        return toRender;
    },

    renderReadOnlyOverlay:function(){
        var toRender="";

        if((this.props.journeyData.isAdaptiveJourney() && this.props.journeyData.isReadOnly) || this.hasOnlyDeletePermission()){
            toRender=(
                <div className="read-only-overlay">
                    <div className="overlay-content">{this.hasOnlyDeletePermission() ? S.getLocaleText("skillDetailedView.journey.hasOnlyDeletePermission") : S.getLocaleText("trainerView.listing.readOnlyText")}</div>
                </div>
            )
        }
        return toRender;
    },

    onClick: function () {
        this.props.onClick(this.props.journeyData.journeyId);
    },

    hasOnlyDeletePermission: function(){
        let journey = this.props.journeyData;
        let user = this.props.user;
        return (journey.createdBy !== user.userId && !journey.isAdaptiveJourney() && user.canDeleteOtherStandardJourneys() && !(user.canViewAnalyticsOfOtherStandardJourneys() || user.canManageLearnersInOtherStandardJourneys() || user.canEditOtherStandardJourneys()))
    },

    openJourneyItem: function () {
        if(!this.hasOnlyDeletePermission()){
            this.props.onEdit(this.props.journeyData.journeyId);
        }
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

});
