Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
import { downloadCertificate } from "../../../../helpers/CertificateHelper";
import StarRating from "../../../../components/StarRating";

SkilltronUI.view.skilldetail.ModuleCompletionPoints = React.createClass({
    PropTypes: {
        onSurveyBtnClick: React.PropTypes.func,
        moduleData: React.PropTypes.object,
        moduleRatingCount: React.PropTypes.number,
        onRatingChange: React.PropTypes.func,
        user: React.PropTypes.object,
        onPopupClose: React.PropTypes.func,
        allAssessmentsAreGraded: React.PropTypes.bool,
        canShowShareToOthers: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onRatingChange: Utils.emptyFn,
            onSurveyBtnClick: Utils.emptyFn,
            onPopupClose: Utils.emptyFn,
            allAssessmentsAreGraded: false,
            canShowShareToOthers: false
        }
    },

    isSurveyAvailable: function () {
        var metaInformation = this.props.moduleData.metaInformation;
        var isSurveyAvailable = false;
        if (metaInformation && (metaInformation !== null && metaInformation !== "")) {
            var metaInfo = JSON.parse(metaInformation);
            isSurveyAvailable = (typeof metaInfo.surveyId !== "undefined" && metaInfo.surveyId !== "" && metaInfo.surveyId !== null);
        }
        return isSurveyAvailable;
    },

    renderPlusTxt: function (point) {
        return (point > 10 && (point % 10) != 0) ? "+" : "";
    },

    findFloorValue: function (point) {
        return point > 10 ? (Math.floor(point / 10) * 10) : point;
    },

    renderShareButton: function () {
        if (this.props.canShowShareToOthers) {
            return <div className={"share-btn-container"}>
                <AppButton
                    buttonCls={"share-btn"}
                    buttonIconCls={"icon-share"}
                    isNewIcon={true}
                    clickHandler={this.props.displayShareModuleView}
                    buttonLabel={S.getLocaleText("moduleDetailedView.listing.shareWithOthers")}/>
            </div>
        }
    },

    render: function () {
        var toRender = "";
        var moduleData = this.props.moduleData;
        var completionPoints = moduleData.moduleCompletionPoints;
        var milestoneStars = ['white-star', 'white-star2', 'violet-star', 'yellow-star']
        if (completionPoints !== null) {
            var certificatePreference = this.props.user.getModuleCertificateConfiguration();
            var isSurveyAvailable = this.isSurveyAvailable() || (moduleData.evaluationId !== 0 && moduleData.isSurveyEnabled);
            var isSurveyTaken = (!isSurveyAvailable || (moduleData.isSurveyTaken()));

            var surveyBtn = "", certificateBtn = "";

            var selfPacedCertificate = certificatePreference.find(function (certificate) {
                return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
            });
            var isTemplatesConfigured = selfPacedCertificate && selfPacedCertificate.preferredCertificateDesignIds.length > 0;
            var canShowCerficateButton = this.props.allAssessmentsAreGraded;
            if (moduleData.isSelfPaced() && moduleData.isComplete && isSurveyAvailable && !moduleData.isSurveyTaken()) {
                surveyBtn = <AppButton buttonCls="close-alert-button cta-button take-survey-btn"
                                       buttonIconCls="icon-survey"
                                       isNewIcon={true}
                                       buttonLabel={S.getLocaleText("moduleDetailedView.listing.takeSurveyLabel")}
                                       clickHandler={this.props.onSurveyBtnClick}/>
            } else if ((moduleData.isComplete && (moduleData.isCertificateAvailable && isTemplatesConfigured)) && canShowCerficateButton && isSurveyTaken) {
                certificateBtn = <AppButton buttonCls="close-alert-button cta-button certificate-btn"
                                            buttonIconCls="icon-download"
                                            isNewIcon={true}
                                            buttonLabel={S.getLocaleText("skillDetailedView.creation.certificateLabel")}
                                            clickHandler={downloadCertificate.bind(this, Skilltron.model.UserCertificate.CertificateTypes.INTERNAL, moduleData.moduleId)}/>;
            }
            var modulePointsTxt = "", earlyCompletionPts = "", assessmentPoints = "", congratsText = "",
                milestoneImage = "";
            if (completionPoints.modulePoints) {
                var modulePlusTxt = this.renderPlusTxt(completionPoints.modulePoints);
                var modulePoint = this.findFloorValue(completionPoints.modulePoints);
                var modulePointsText = this.findFloorValue(completionPoints.modulePoints) === 1 ? S.getLocaleText("moduleDetailedView.listing.point").format(S.getLocaleText("moduleDetailedView.listing.modulePoints")) : S.getLocaleText("moduleDetailedView.listing.points").format(S.getLocaleText("moduleDetailedView.listing.modulePoints"));
                modulePointsTxt =
                    <div
                        className={"module-points"}>
                        <img className="points-img" src="Images/illustrations/star.svg"/>
                        <div>
                            <span className={"bonus-points"}>
                                <AnimatedCounter duration={1000} number={modulePoint}/>
                                {modulePlusTxt}
                            </span>
                            <span className={"earned-points"}>
                                {modulePointsText}
                            </span>
                        </div>
                    </div>;
            }
            if (completionPoints.earlyCompletionPoints) {
                var earlyPointPlusTxt = this.renderPlusTxt(completionPoints.earlyCompletionPoints);
                var earlyCompletionPoint = this.findFloorValue(completionPoints.earlyCompletionPoints);
                var earlyCompletionPointsText = this.findFloorValue(completionPoints.earlyCompletionPoints) === 1 ? S.getLocaleText("moduleDetailedView.listing.point").format(S.getLocaleText("moduleDetailedView.listing.earlyCompletionPoints")) : S.getLocaleText("moduleDetailedView.listing.points").format(S.getLocaleText("moduleDetailedView.listing.earlyCompletionPoints"));
                earlyCompletionPts = <div
                    className={"module-points early-completion"}>
                    <img className="points-img" src="Images/illustrations/star.svg"/>
                    <div>
                        <span className={"bonus-points"}>
                            <AnimatedCounter duration={1000} number={earlyCompletionPoint}/>
                            {earlyPointPlusTxt}
                        </span>
                        <span className={"earned-points"}>
                            {earlyCompletionPointsText}
                        </span>
                    </div>
                </div>;
            }
            if (completionPoints.assessmentPoints) {
                var assessmentPlusTxt = this.renderPlusTxt(completionPoints.assessmentPoints);
                var assessmentPoint = this.findFloorValue(completionPoints.assessmentPoints);
                var assessmentPointsText = this.findFloorValue(completionPoints.assessmentPoints) === 1 ? S.getLocaleText("moduleDetailedView.listing.point").format(S.getLocaleText("moduleDetailedView.listing.assessmentPoints")) : S.getLocaleText("moduleDetailedView.listing.points").format(S.getLocaleText("moduleDetailedView.listing.assessmentPoints"));
                assessmentPoints = <div
                    className={"module-points assessment-points"}>
                    <img className="points-img" src="Images/illustrations/star.svg"/>
                    <div>
                        <span className={"bonus-points"}>
                            <AnimatedCounter duration={1000} number={assessmentPoint}/>
                            {assessmentPlusTxt}
                        </span>
                        <span className={"earned-points"}>
                            {assessmentPointsText}
                        </span>
                    </div>
                </div>;
            }

            congratsText = <div
                className={"module-points assessment-points congrats-message"}>
                {S.getLocaleText("moduleDetailedView.listing.moduleCompletionSuccess")}
                <p className={"earned-points module-name"} title={this.props.moduleData.name}>
                    {this.props.moduleData.name}
                </p>
            </div>

            milestoneImage = <div className={"img-ctr "}>
                <img className="img left-feather" src="Images/illustrations/left-feather.svg"/>
                <div className={"milestone-ctr"}>
                    <div className={"milestone-text-ctr"}>
                        <span
                            className={"milestone-text"}>{S.getLocaleText("moduleDetailedView.listing.milestoneAchieved")}</span>
                    </div>
                    <img className="congrats-flag" src="Images/illustrations/congrats-flag.svg"/>
                </div>
                <img className="img right-feather" src="Images/illustrations/right-feather.svg"/>
                <span className={"milsestone-stars"}>
                        {milestoneStars.map(function (star, index) {
                            return <AppIcon
                                key={index}
                                ctrCls={star}
                                iconCls="icon-rating-star-fill-18"
                                isNewIcon={true}/>
                        })}
                    </span>
            </div>;

            var popUpContent = <div className={"completion-popup-content corp-user-confirm-box"}>
                <div className={"btn-container"}>
                    <AppButton
                        buttonCls={"close-btn"}
                        buttonIconCls={"corp-close-icon"}
                        isNewIcon={true}
                        clickHandler={this.props.onPopupClose}/>
                </div>
                <div className={"points-section"}>
                    <div className={"congrats-heading"}>
                        {S.getLocaleText("skillDetailedView.journey.congratulations")}
                    </div>
                    {milestoneImage}
                    <div className={"btn-ctr"}>
                        {surveyBtn}
                        {certificateBtn}
                    </div>
                    <div className={"points-list"}>
                        {congratsText}
                        <div className={"completion-points"}>
                            {modulePointsTxt}
                            {earlyCompletionPts}
                            {assessmentPoints}
                        </div>
                    </div>
                </div>
                {this.props.user.isCreatorEconomyEnabled() && 
                        this.props.moduleData.canShowStarRating() &&
                            this.renderStarRatings()}
                {this.renderShareButton()}
            </div>;
            toRender = this.renderPopupwithContent(popUpContent);
        }
        return toRender;
    },

    renderStarRatings: function () {
        return <div className={"star-rating-container"}>
            <div className="rate-module">{S.getLocaleText("moduleDetailedView.listing.rateThisModule")}</div>
            <StarRating
                total={5}
                rating={this.props.moduleRatingCount}
                onChange={this.props.onRatingChange}/>
        </div>
    },

    renderPopupwithContent: function (popUpContent) {
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
            {popUpContent}
        </SkilltronUI.util.LocalizedOverlay>
    }
});
