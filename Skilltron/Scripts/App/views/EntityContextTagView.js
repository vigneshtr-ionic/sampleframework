Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.EntityContextTagView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        showPrimary: React.PropTypes.bool,
        showSecondary: React.PropTypes.bool,
        entityContextType: React.PropTypes.number,
        selectedPrimaryTags: React.PropTypes.array,
        selectedSecondaryTags: React.PropTypes.array,
        onTagUpdate: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            showPrimary: true,
            showSecondary: true,
            entityContextType: Skilltron.model.EntityContextTypes.JOURNEY,
            primaryTagHeadingMsg: "",
            selectedPrimaryTags: [],
            selectedSecondaryTags: [],
            onTagUpdate: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            tags:[],
            selectedPrimary: [],
            selectedSecondary: [],
            key: new Date().valueOf()
        }
    },

    componentDidMount: function () {
        this.getTagDetails();
    },

    getTagDetails: function () {
        var me = this;
        var getAllTagsBasedonType = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/tags?contextType={0}".format(me.props.entityContextType)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allTags = JSON.parse(data);
                var selectedPrimaryTag = [];
                var selectedSecondaryTag = [];
                if(me.props.selectedPrimaryTags.length > 0){
                    selectedPrimaryTag = allTags.filter(function(item){
                        return me.props.selectedPrimaryTags.includes(item.tagId)
                        }).map(function(tag){
                            return {
                                label: tag.tagName,
                                value: tag.tagId
                            }
                        })
                }
                if(me.props.selectedSecondaryTags.length > 0){
                    selectedSecondaryTag = allTags.filter(function(item){
                        return me.props.selectedSecondaryTags.includes(item.tagId)
                        }).map(function(tag){
                            return {
                                label: tag.tagName,
                                value: tag.tagId
                            }
                        })
                }
                me.setState({
                    tags: allTags,
                    selectedPrimary: selectedPrimaryTag,
                    selectedSecondary: selectedSecondaryTag,
                    key: new Date().valueOf(),
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getAllTagsBasedonType.submitRequest();
    },

    showData: function () {
        return this.renderTags();
    },

    showFetchingMessage: function () {
        return this.renderTags();
    },

    showEmptyData: function () {
        return this.renderTags();
    },

    renderTags: function () {
        var tagHeading = this.props.tagHeading ? this.props.tagHeading: S.getLocaleText("skillDetailedView.journey.tags.tagHeadings");
        var primaryTagOptions = [], secondaryTagOptions = [];
        this.state.tags.forEach(function (tag) {
            if(!this.state.selectedSecondary.find(function(selectedtag){return selectedtag.value === tag.tagId})){
                primaryTagOptions.push({
                    value: tag.tagId,
                    label: tag.tagName
                });
            }
        },this);
        this.state.tags.forEach(function (tag) {
            if(!this.state.selectedPrimary.find(function(selectedtag){return selectedtag.value === tag.tagId})){
                secondaryTagOptions.push({
                    value: tag.tagId,
                    label: tag.tagName
                });
            }
        },this);

        return (<div className={"entity-tags"} key={this.state.key}>
            <div className={"tags-heading"}>
                {tagHeading}
            </div>
            <div className={"tag-rows"}>
                {this.props.showPrimary ?
                <div className="primary-tag">
                    <div className="input-label-item">
                        {this.props.showPrimary && this.props.showSecondary && S.getLocaleText("skillDetailedView.creation.moduleTag1")}
                    </div>
                    <Creatable className="type-selector v2"
                               clearable={true}
                               searchable={true}
                               ignoreCase={true}
                               disabled={this.state.loadingState != SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE}
                               value={this.state.selectedPrimary}
                               onNewOptionClick={this.addNewTag.bind(this, true)}
                               onChange={this.updateSelection.bind(this, true)}
                               backspaceToRemoveMessage={""}
                               scrollMenuIntoView={false}
                               noResultsText={S.getLocaleText("skillDetailedView.creation.moduleSettings.noTagsAvailable").format(this.props.showPrimary && this.props.showSecondary? S.getLocaleText("skillDetailedView.creation.moduleTag1") : this.props.tagHeading) }
                               multi={true}
                               placeholder={S.getLocaleText("skillDetailedView.journey.tags.placeholderTags")}
                               options={primaryTagOptions}/>
                    <div className="tag-desc">
                        {S.getLocaleText("skillDetailedView.journey.tags.tagsDescription")}
                    </div>
                </div> : ""}
                {this.props.showSecondary ?
                <div className="secondary-tag">
                    <div className="input-label-item">
                        {S.getLocaleText("skillDetailedView.creation.moduleTag2")}
                    </div>
                    <Creatable className="type-selector v2"
                               clearable={true}
                               searchable={true}
                               ignoreCase={true}
                               disabled={this.state.loadingState != SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE}
                               value={this.state.selectedSecondary}
                               onNewOptionClick={this.addNewTag.bind(this, false)}
                               onChange={this.updateSelection.bind(this, false)}
                               backspaceToRemoveMessage={""}
                               scrollMenuIntoView={false}
                               noResultsText={S.getLocaleText("skillDetailedView.creation.moduleSettings.noTagsAvailable").format(S.getLocaleText("skillDetailedView.creation.moduleTag2"))}
                               multi={true}
                               placeholder={S.getLocaleText("skillDetailedView.journey.tags.placeholderTags")}
                               options={secondaryTagOptions}/>
                    <div className="tag-desc">
                    </div>
                </div>: ""}
            </div>
        </div>)
    },

    addNewTag: function (isPrimary, tagOption) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.creatingTags").format(isPrimary ? this.props.showPrimary && this.props.showSecondary ? S.getLocaleText("skillDetailedView.creation.moduleTag1") : this.props.tagHeading :
                S.getLocaleText("skillDetailedView.creation.moduleTag2"))
        });
        var saveNewTagOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/tags?tagName={0}&contextType={1}".format(tagOption.label, me.props.entityContextType)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var tag = JSON.parse(response);
                var currentTag = {
                    label : tag.tagName,
                    value :  tag.tagId
                }
                var tagIds = [];
                var allTags = me.state.tags;
                allTags.push(tag);
                if (isPrimary) {
                    var primaryTags = me.state.selectedPrimary;
                    primaryTags.push(currentTag);

                    tagIds = primaryTags.map(function(tag){
                        return tag.value
                    })
                    me.setState({
                        tags: allTags,
                        selectedPrimary: primaryTags,
                        key: new Date().valueOf()
                    });
                } else {
                    var secondaryTags = me.state.selectedSecondary;
                    secondaryTags.push(currentTag);

                    tagIds = secondaryTags.map(function(tag){
                        return tag.value
                    })
                    me.setState({
                        tags: allTags,
                        selectedSecondary: secondaryTags,
                        key: new Date().valueOf()
                    });
                }

                me.props.onTagUpdate(tagIds,isPrimary)
            }
        });
        saveNewTagOperation.submitRequest();
    },

    updateSelection: function (isPrimary, selectedOptions) {
        if (isPrimary) {
            this.setState({
                selectedPrimary: selectedOptions
            });
        } else {
            this.setState({
                selectedSecondary: selectedOptions
            });
        }
        var tagIds = selectedOptions.map(function(tag){
            return tag.value
        })
        this.props.onTagUpdate(tagIds,isPrimary)
    },

});