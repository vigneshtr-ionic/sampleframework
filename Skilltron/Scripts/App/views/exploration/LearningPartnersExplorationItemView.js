import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

const LearningPartnersExplorationItemView = React.createClass({
    propTypes: {
        partnerData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        isLoading:React.PropTypes.bool
    },
    getDefaultProps:function(){
        return {
            isLoading:false
        }
    },

    render: function () {
        var partnerDescription = "", partnerImage="";
        var loadingCls=this.props.isLoading ? "show-loading-animation" : "";
        var isDashboardView = this.props.user.isLearnerDashboardEnabled();
        if (String.isRichText(this.props.partnerData.partnerDescription)) {
            partnerDescription = (<div className="module-description"
                                       dangerouslySetInnerHTML={{__html: this.props.partnerData.partnerDescription.sanitizeForXSS()}}/>);
        } else {
            partnerDescription = (<div className="module-description show-loading-placeholder">
                {this.props.partnerData.partnerDescription}
            </div>);
        }

        var image = this.props.partnerData.partnerPosterImage || this.props.partnerData.imageUrl;
        if (image) {
            partnerImage = <SkilltronUI.util.SlickImage imageUrl={image}
                                                        ctrCls="partner-image slick-image module-image slick-image-loaded"/>;
        }

        var curatedCount = this.props.partnerData.moduleCount;
        if (this.props.partnerData.moduleCount > 10 && this.props.partnerData.moduleCount % 10 > 0) {
            curatedCount = (10 * Math.floor(this.props.partnerData.moduleCount / 10)) + "+";
        }
        var courseText = this.props.partnerData.moduleCount === 1 ?
            S.getLocaleText("common.module") : S.getLocaleText("common.modules");
        var tagText="{0} {1}".format(curatedCount, courseText);

        if(this.props.partnerData.artifactCount && this.props.partnerData.artifactCount > 0) {
            var artifactLbl = this.props.partnerData.artifactCount === 1 ? S.getLocaleText("common.artefact") : S.getLocaleText("common.artefacts");
            if(curatedCount === 0) {
                tagText = "{0} {1}".format(this.props.partnerData.artifactCount, artifactLbl)
            } else {
                tagText = "{0} & {1} {2}".format(tagText, this.props.partnerData.artifactCount, artifactLbl)
            }
        }

        return (
            <div className={`learning-partner-card ${isDashboardView ? "dashboard" : ""}`} onClick={this.onModuleItemClick}>
                <div className={"img-container {0}".format(loadingCls)}>
                    {partnerImage}
                </div>
                <div className={"partner-details "}>
                    <div className={"partner-name {0}".format(loadingCls)} title={Skilltron.model.quiz.QuizQuestion.getQuestionAsText(this.props.partnerData.partnerCaption)}>
                        {this.props.partnerData.partnerCaption}
                    </div>
                    <div className={"partner-description {0}".format(loadingCls)} title={Skilltron.model.quiz.QuizQuestion.getQuestionAsText(this.props.partnerData.partnerDescription)}>
                        {partnerDescription}
                    </div>
                    <div className={"course-count {0}".format(loadingCls)}>
                        <SkilltronUI.util.AppTag title={tagText} />
                    </div>
                </div>
            </div>
        );
    },

    onModuleItemClick: function () {
        var keyword=this.props.partnerData.partnerKeyword;
        if(this.props.user.isCerebroSearchEnabled()) {
            let path = "";
            var searchFilterConfig =  this.props.partnerData.searchFilter ? JSON.parse(this.props.partnerData.searchFilter) : {};
            if(Object.keys(searchFilterConfig).length > 0) {
                if(searchFilterConfig?.isSearchable) {
                    path = "/l/searchV2/{0}".format(searchFilterConfig?.options[0] || "*");
                } else {
                    var metaData ={};
                    metaData[searchFilterConfig?.fieldName] = searchFilterConfig?.options || [];
                    var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);  
                    path = "/l/searchV2/*/{0}".format(meta)
                } 
            } else {

                var metaData = {
                    "provider_name.keyword": [keyword]
                };
                var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
                path = "/l/searchV2/*/{0}".format(meta)
            }
            Skilltron.app.AppHelper.navigateToUrl(path, false);
        } else {
            Skilltron.app.AppHelper.storeUserSearchViewPreference({}); // Clearing Search preference, Since we are showing providers only they have access to..
            Skilltron.app.AppHelper.fire('corporateflow:clicklearningpartner',keyword);
        }

    },

    getUniqueId: function () {
        return `learning-partners-exploration-item-1743655159548-${this.props.partnerData.partnerId}`
    }

});
SkilltronUI.view.exploration.LearningPartnersExplorationItemView = withUniqueId(LearningPartnersExplorationItemView)