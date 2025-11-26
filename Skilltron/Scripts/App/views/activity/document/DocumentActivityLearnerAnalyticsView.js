Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document")

SkilltronUI.view.document.DocumentActivityLearnerAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        documentActivity: React.PropTypes.object.isRequired,
        onBackToDocument: React.PropTypes.func,
        onDone: React.PropTypes.func,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onBackToDocument: Utils.emptyFnm,
            onDone: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            viewsCount: 0,
            viewersCount: 0,
            selectedPageForAnalyticsDrillDown: -1, // drill down details fo analytics views
            selectedPageForView: -1, // to view document of selected page
            selectedPageForAnalyticsSummary: -1 // to view view details for touch devices.
        };
    },

    componentDidMount: function () {
        var me = this;
        var getDocumentActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/fetchLearnerActivityAnalytics/{0}".format(this.props.documentActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var analyticsDetails = JSON.parse(data);
                var documentViewAnalyticsData = new Skilltron.activity.model.DocumentActivityLearnerAnalyticsModel({
                    viewerExperienceDetails: analyticsDetails.viewerExperienceDetails,
                    activityVolume: analyticsDetails.activityVolume
                });

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    viewsCount: analyticsDetails.viewCount,
                    viewersCount: analyticsDetails.uniqueViewerCount,
                    documentViewAnalytics: documentViewAnalyticsData.getDocumentOverAllAnalytics()
                });
            }
        });
        getDocumentActivityDetails.submitRequest();
    },

    showEmptyData: function () {
        return false;
    },

    showFetchingMessage: function () {
        var msg = S.getLocaleText("documentActivityView.learnerAnalytics.fetchingInProgress");
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", msg, true);
    },

    showData: function () {
        var pageItems = [], pagesInfo = this.props.documentActivity.convertedPagesInfo;
        var isImage = Skilltron.model.FileProcessing.SupportedImageExtensions.contains(this.props.documentActivity.extension.toLowerCase());
        pagesInfo.forEach(function (pageInfo, i) {
            var itemToRender, pageNumber = i + 1, size;
            size = new Heuristix.Size(pageInfo.previewSize);
            if (Heuristix.support.isMobilePhone()) {
                size.resizeTo(Math.ceil(size.width / 2), Math.ceil(size.height / 2));
            }
            if (isImage) {
                size = this.resizeToDisplay(pageInfo.pageSize);
            }
            var averageTimeSpentSeconds = (this.state.documentViewAnalytics[i]) ? Math.round(this.state.documentViewAnalytics[i].averageTimeSpent / 1000) : 0;
            var overlayClassName = this.getOverlayClassName(averageTimeSpentSeconds);
            var viewersPercentage = (this.state.documentViewAnalytics[i]) ? (this.state.documentViewAnalytics[i].viewersCount / this.state.viewsCount) * 100 : 0;
            var viewersCount = (this.state.documentViewAnalytics[i]) ? this.state.documentViewAnalytics[i].viewersCount : 0;
            var percentageStyle = {
                width: "{0}%".format(viewersPercentage)
            };

            var analyticsSummaryCls = this.state.selectedPageForAnalyticsSummary === pageNumber ? 'page-item page-item-thumbnail selected' : 'page-item page-item-thumbnail';
            var humanizedText = Date.formatToHumanizedText(averageTimeSpentSeconds);
            itemToRender = (
                <li key={pageNumber}
                    className={analyticsSummaryCls} onClick={this.showDetailsOfDocument.bind(this, pageNumber)}>
                    <div className="thumbnail-container"
                         style={{width: size.width + "px", height: size.height + "px"}}>
                        <div className={"document-analytics-overlay {0}".format(overlayClassName)}>
                        </div>
                        <img className="page-item-image" src={pageInfo.previewUrl}/>
                        <div className="page-number">{pageNumber}</div>
                        <div className="details-container">
                            <div className="details-text">
                                <div className="average-time-text">
                                    <div
                                        className="average-value">{humanizedText}</div>
                                    <div>{S.getLocaleText("documentActivityView.perViewText")}</div>
                                    <div>
                                        <AppButton buttonIconCls="icon-analytics"
                                                   clickHandler={this.onDocumentPageClick.bind(this, pageNumber)}/>
                                        <AppButton buttonIconCls="icon-view"
                                                   clickHandler={this.onViewDocument.bind(this, pageNumber)}/>
                                    </div>
                                </div>
                                <div className="views-text-container">
                                    <div
                                        className="views-text">{viewersCount}
                                        <span
                                            className="views-all-text">{S.getLocaleText("documentActivityView.noOfViews").format(this.state.viewsCount)}</span>
                                    </div>
                                    <div className="indicator">
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                    <div className="document-learner-progress">
                        <div style={percentageStyle}></div>
                    </div>

                </li>);
            pageItems.push(itemToRender);
        }, this);

        var analyticsDetailsView = this.renderDetailsOnIndividualPageViews();
        var analyticsDocumentView = this.renderDocumentSelectedView();

        var ctrCls = this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar";
        return (
            <div className={ctrCls + " document-activity-viewer document-learner-analytics include-embed-buttons"}>
                <div className="viewer-heading">
                    <div className="heading-text">
                        {S.getLocaleText("documentActivityView.learnerAnalytics.thumbnailView.heading")}
                    </div>
                </div>
                <div className="page-items-listing-container" ref="pageItemsListing">
                    <ul className="page-items-listing thumbnails">
                        {pageItems}
                    </ul>
                    {analyticsDetailsView}
                    {analyticsDocumentView}
                </div>
                <div className="row">
                    <SkilltronUI.view.document.DocumentViewershipLegend/>
                    <div className="col-md-3 col-xs-12 viewer-count-summary">
                        <SkilltronUI.util.ScalarDisplay ctrCls="col-xs-6"
                                                        displayValue={this.state.viewsCount}
                                                        clsName="icon-view"
                                                        caption={S.getLocaleText("documentActivityView.learnerAnalyticsView.scalarDisplayViewCaption")}/>
                        <SkilltronUI.util.ScalarDisplay ctrCls="col-xs-6"
                                                        caption={S.getLocaleText("documentActivityView.learnerAnalyticsView.scalarDisplayViewCaption")}
                                                        clsName="icon-learner" displayValue={this.state.viewersCount}/>
                    </div>
                </div>
            </div>
        );
    },

    resizeToDisplay: function (naturalSize) {
        var newSize = new Heuristix.Size(naturalSize),
            listContainer = this.refs.pageItemsListing;

        var availableWidth;
        if (listContainer) {
            availableWidth = parseInt(listContainer.getBoundingClientRect().width) - 20 - 20; // Padding + scrollbar
        } else {
            // If listContainer is not ready yet, use the body to assess the available width.
            // NOTE: This part makes assumptions on the layout of the DocumentViewer on the page.
            availableWidth = parseInt(document.body.getBoundingClientRect().width) - 20;
        }

        if (newSize.width > availableWidth) {
            newSize.resizeTo(availableWidth, Math.floor(availableWidth / newSize.getAspectRatio()));
        }

        return newSize;
    },

    getViewCount: function (currentIndex) {
        var viewerDetails = this.state.documentViewAnalytics[(this.state.selectedPageForAnalyticsDrillDown - 1)].viewers;
        var userDetail = viewerDetails[currentIndex];
        var viewCount = 1;
        for (var i = 0; i < currentIndex; i++) {
            if (userDetail.userId == viewerDetails[i].userId) {
                viewCount++;
            }
        }
        return viewCount;
    },

    // 'selectedPageForView' is to view the document in a overlay
    onViewDocument: function (pagenumber, e) {
        this.setState({
            selectedPageForView: pagenumber
        });
        e.stopPropagation();
    },

    hideAnalyticDocumentView: function () {
        this.setState({
            selectedPageForView: -1
        });
    },

    renderDocumentSelectedView: function () {
        if (this.state.selectedPageForView === -1) {
            return false;
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="document-activity-analytics-overlay">
                    <AppButton clickHandler={this.hideAnalyticDocumentView} buttonIconCls="icon-close-delete"
                               buttonCls="secondary-button overlay-close"/>
                    <div className="document-activity-analytics-details document-viewer">
                        <SkilltronUI.view.document.DocumentViewer documentActivity={this.props.documentActivity}
                                                                  user={this.props.user}
                                                                  selectedPageFromAnalytics={this.state.selectedPageForView}
                                                                  viewState={3}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    // 'selectedPageForAnalyticsDrillDown' is to show drilldown view for document view analytics
    onDocumentPageClick: function (pageNumber, e) {
        this.setState({
            selectedPageForAnalyticsDrillDown: pageNumber
        });
        e.stopPropagation();
    },

    hideDetailedAnalytics: function () {
        this.setState({
            selectedPageForAnalyticsDrillDown: -1
        });
    },

    renderDetailsOnIndividualPageViews: function () {
        var me = this;
        if (this.state.selectedPageForAnalyticsDrillDown === -1) {
            return false;
        }
        var documentViewAnalyticsDetails = this.state.documentViewAnalytics[(this.state.selectedPageForAnalyticsDrillDown - 1)];

        var renderName = function (data) {
            var viewCount = me.getViewCount(documentViewAnalyticsDetails.viewers.indexOf(data));
            var name = (viewCount > 1 ? (S.getLocaleText("documentActivityView.learnerAnalyticsView.individualPageView").format(data.firstName, data.lastName, viewCount)) : ("{0} {1}".format(data.firstName, data.lastName)));
            return (<div>
                {"{0}".format(name)}
            </div>)
        };

        var renderTimeSpent = function (data) {
            var timeSpentInSeconds = Math.round(data.timeSpent / 1000);
            var humanizedDuration = Date.formatToHumanizedText(timeSpentInSeconds);
            return (<div className="duration-text">
                <AppIcon iconCls="icon-timer" ctrCls="hidden-sm hidden-md hidden-lg"/>
                <span className="hidden-sm hidden-md hidden-lg">{humanizedDuration}</span>
                <span className="hidden-xs">{humanizedDuration}</span>
            </div>)
        };

        var renderStartDate = function (data) {
            var startDate = moment(data.startDate);
            return (<div>
                {startDate.format("Do MMM, YYYY")}
            </div>);
        };

        var columns = [
            {
                key: "firstName",
                name: S.getLocaleText("documentActivityView.learnerAnalytics.detailedView.learnerColumnName"),
                cls: "col-sm-3 col-xs-12 break-long-text user-name ",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: renderName
            },
            {
                key: "userStatus",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.userStatusColumnName"),
                cls: "col-sm-3 col-xs-12 break-long-text user-name ",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return Skilltron.model.User.getUserStatus(data.userStatus);
                }
            },
            {
                key: "startDate",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.viewedOnColumnName"),
                cls: "col-sm-3 col-xs-6 break-long-text ",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: renderStartDate
            },
            {
                key: "timeSpent",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.durationColumnName"),
                cls: "col-sm-3 col-xs-6 break-long-text ",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: renderTimeSpent
            }
        ];

        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="document-activity-analytics-overlay">
                    <div className="document-analytics-details-header">
                        <div className="document-analytics-details-title">
                            {S.getLocaleText("documentActivityView.learnerAnalytics.detailedView.heading").format(this.state.selectedPageForAnalyticsDrillDown)}
                        </div>
                        <AppButton clickHandler={this.hideDetailedAnalytics} buttonIconCls="icon-close-delete"
                                   buttonCls="secondary-button"/>
                    </div>
                    <SkilltronUI.util.GridWidget ctrCls="document-activity-analytics-details" columns={columns}
                                                 rowsData={documentViewAnalyticsDetails.viewers}
                                                 sortColumn="firstName"/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    //hover replacement for touchdevices.
    // for touch devices 'selectedPageForAnalyticsSummary' is used to show the hover details
    showDetailsOfDocument: function (pagenumber) {
        if (Heuristix.support.isMobilePhone() || Heuristix.support.isTablet()) {
            var selectedPageForAnalyticsSummary = (this.state.selectedPageForAnalyticsSummary === pagenumber) ? -1 : pagenumber;
            this.setState({
                selectedPageForAnalyticsSummary: selectedPageForAnalyticsSummary
            })
        }
    },

    //level 1 starts with the lowest value.
    getOverlayClassName: function (averageTimeSpentSeconds) {
        if (averageTimeSpentSeconds > 180) {
            return 'level-5';
        }
        else if (averageTimeSpentSeconds > 120 && averageTimeSpentSeconds <= 180) {
            return 'level-4';
        }
        else if (averageTimeSpentSeconds > 60 && averageTimeSpentSeconds <= 120) {
            return 'level-3';
        }
        else if (averageTimeSpentSeconds > 20 && averageTimeSpentSeconds <= 60) {
            return 'level-2';
        }
        else {
            return 'level-1';
        }
    }
});
