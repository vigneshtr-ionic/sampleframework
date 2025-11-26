Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.CourseCollectionsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.SessionPersisterMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetCount: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetCount: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            isFullScreen:false
        };
    },

    getInitialState: function getInitialState() {
        return {
            courseCollections: [],
            selectedCollectionTypeFilter: 0 // 0 - All, 1 - Open For all, 2 - Curated For me
        };
    },

    componentDidMount: function () {
        this._fetched=false;
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView",this.onWidgetInView);
        if(this.props.isFullScreen){
            this.getLearningPartners();
        }
    },
    componentWillUnmount:function(){
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView",this.onWidgetInView);
    },

    onWidgetInView:function(widgetId){
        if(widgetId==="courseCollectionsView"){
            if(!this._fetched){
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getCourseCollections();
            }
        }
    },

    getSessionStateVariableMap: function () {
        var map = {};
        map[Skilltron.app.StaticDataHelper.LearnerViewCachedItems.courseCollectionsWidget] = {
            "selectedCollectionTypeFilter": 0
        };
        return map;
    },

    getCourseCollections: function () {
        var sessionInitialState = this.getSessionInitialState(),
            selectedCollectionTypeFilter = this.state.selectedCollectionTypeFilter;
        if (sessionInitialState && sessionInitialState.selectedCollectionTypeFilter > 0) {
            selectedCollectionTypeFilter = sessionInitialState.selectedCollectionTypeFilter;
        }

        this._fetched = true;
        var me = this, collectionsAppUrl = "https://disprzdpuk.disprz.com/collections/";
        var getCourseCollections = new Heuristix.AjaxCaller({
            serviceUrl: collectionsAppUrl + "api/coursecollections/user?dbPointer={0}&userId={1}".format(this.props.user.dbPointer, this.props.user.userId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials:true,
            callback: function callback(data) {
                me.logLoadedTime()
                var results = JSON.parse(data);

                var courseCollections = results.map(function (result, i) {
                    return {
                        partnerId: 10000 + (i + 1),
                        partnerKeyword: "tag:" + result.moduleTagName,
                        partnerCaption: result.name,
                        partnerDescription: result.description,
                        collectionType: result.collectionType,
                        moduleCount: result.courseCount,
                        artifactCount: result.artifactCount,
                        imageUrl: collectionsAppUrl + result.imageUrl
                    };
                });
                me.setState({
                    courseCollections: courseCollections,
                    selectedCollectionTypeFilter: selectedCollectionTypeFilter,
                    loadingState: courseCollections.length === 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
                var isEmptyWidget = courseCollections.length === 0;
                var onRender = {
                    isEmptyWidget: isEmptyWidget,
                    additionalItemsToRender: isEmptyWidget ? [] : [me.checkAndRenderCollectionTypeFilter()],
                    showViewAll: false
                };
                me.props.onRendered(onRender);
            }
        });
        getCourseCollections.submitRequest();
    },

    showFetchingMessage: function () {
        return this.renderCollections();
    },

    showData: function () {
        return this.renderCollections();
    },

    showEmptyData: function() {
        return <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="empty-learner-widget"
                    isNewIcon={true}/>
    },

    renderCollections: function () {
        var toRender = [], isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            courseCollections = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ?
                this.state.courseCollections : this.getCourseCollectionsMockData();

        if (this.state.selectedCollectionTypeFilter > 0) {
            courseCollections = courseCollections.filter(function (c) {
                return c.collectionType === this.state.selectedCollectionTypeFilter;
            }, this);
        }

        courseCollections.forEach(function (partnerObject) {
            toRender.push(
                <SkilltronUI.view.exploration.LearningPartnersExplorationItemView
                    key={partnerObject.partnerId}
                    user={this.props.user}
                    partnerData={partnerObject}
                    isLoading={isLoading}
                />);
        }, this);

        return (
            <SkilltronUI.util.HorizontalScroller ctrCls="learning-partners-scroller" isLoading={isLoading}>
                <div className="learning-partners-ctr">
                    <div className={"learning-partners-listing {0}".format(!isLoading ? "loaded" : "")}>
                        {toRender}
                    </div>
                </div>
            </SkilltronUI.util.HorizontalScroller>);
    },

    checkAndRenderCollectionTypeFilter: function () {
        var UserCollectionTypes = {
            OPEN_TO_ALL: 1,
            CURATED_FOR_ME: 2,
            NOT_FOR_ME: 0
        };
        var openForAll = this.state.courseCollections.filter(function (c) {
            return c.collectionType === UserCollectionTypes.OPEN_TO_ALL;
        });
        var curatedForMe = this.state.courseCollections.filter(function (c) {
            return c.collectionType === UserCollectionTypes.CURATED_FOR_ME;
        });
        if (openForAll.length > 0 && curatedForMe.length > 0) {
            var filterOptions = [
                {
                    value: 0,
                    label: "{0} ({1})".format("All Collections", this.state.courseCollections.length)
                },
                {
                    value: UserCollectionTypes.OPEN_TO_ALL,
                    label: "{0} ({1})".format("Open for all", openForAll.length)
                },
                {
                    value: UserCollectionTypes.CURATED_FOR_ME,
                    label: "{0} ({1})".format("Curated for me", curatedForMe.length)
                }
            ];
            var selectedOption = filterOptions.find(function (o) {
                return o.value === this.state.selectedCollectionTypeFilter;
            }, this);
            return (
                <div className="learner-sort-ctr" key="collection-type-filter">
                    <AppIcon ctrCls="sort-icon" iconCls="icon-filter" isNewIcon={false} />
                    <SelectControl className={"learner-sort-dropdown"}
                        value={selectedOption}
                        options={filterOptions}
                        onChange={this.filterByCollectionType}
                        searchable={false}
                        clearable={false} />
                </div>);
        } else {
            return null;
        }
    },

    filterByCollectionType: function (type) {
        this.setState({
            selectedCollectionTypeFilter: type.value
        }, function () {
            var isEmptyWidget = this.state.courseCollections.length === 0;
            var onRender = {
                isEmptyWidget: isEmptyWidget,
                additionalItemsToRender: isEmptyWidget? [] : [this.checkAndRenderCollectionTypeFilter()],
                showViewAll: false
            };
            this.props.onRendered(onRender);
        });
    },

    getCourseCollectionsMockData: function getCourseCollectionsMockData() {
        return [{
            partnerId: 1,
            partnerKeyword: "becomeadatasciencetranslator",
            "partnerCaption": "Become an AI Translator",
            "partnerDescription": "Gain basic understanding of Data Science and Artificial Intelligence. This track is suitable for anyone without prior experience in the field.",
            "moduleCount": "",
            "imageUrl": ""
        }, {
            partnerId: 2,
            partnerKeyword: "employeelifecycle",
            "partnerCaption": "Employee Lifecycle",
            "partnerDescription": "Understand the performance to pay philosophy and access HR system tutorials for managers and employees.",
            "moduleCount": "",
            "imageUrl": ""
        }, {
            partnerId: 3,
            partnerKeyword: "diversitytraining",
            "partnerCaption": "Diversity and Inclusion",
            "partnerDescription": "At Naspers we believe that diverse teams and businesses deliver better results.",
            "moduleCount": "",
            "imageUrl": ""
        }, {
            partnerId: 4,
            partnerKeyword: "\"MyAcademy Compliance\"",
            "partnerCaption": "Compliance Courses",
            "partnerDescription": "Mandatory trainings to be completed by employees working for Naspers majority owned companies",
            "moduleCount": "",
            "imageUrl": ""
        }];
    }

});
