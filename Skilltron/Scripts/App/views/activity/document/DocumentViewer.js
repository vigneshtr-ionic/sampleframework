import EarlyCompletionWarningPopup from '../../../components/EarlyCompletionWarningPopup';
import DisprzBanner from '../../../components/disprz-components/Banner/DisprzBanner';
import MarkAsCompletePopup from '../../../components/MarkAsCompletePopup';
import { checkActivityEarlyCompletion } from '../../../helpers/CheckActivityEarlyCompletion';
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document")

SkilltronUI.view.document.DocumentViewer = React.createClass({
    mixins: [SkilltronUI.mixin.InActiveActivityTrackerMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        canEdit: React.PropTypes.bool,
        canEditSettings: React.PropTypes.bool,
        viewState: React.PropTypes.number,
        onEmbedOperation: React.PropTypes.func,
        onReUpload: React.PropTypes.func,
        onDone: React.PropTypes.func,
        isLearner: React.PropTypes.bool,
        activity: React.PropTypes.object,
        documentActivity: React.PropTypes.object.isRequired,
        showUsageProgress: React.PropTypes.bool,
        canViewAnalytics: React.PropTypes.bool,
        onViewAnalytics: React.PropTypes.func,
        selectedPageFromAnalytics: React.PropTypes.number, // Used to show selected page (alone) within document
        shouldTrackAnalytics: React.PropTypes.bool,
        isPinchZoomNeeded: React.PropTypes.bool,
        reUpload: React.PropTypes.bool,
        moduleId: React.PropTypes.number,
        isHostedModule:React.PropTypes.bool,
        isUploadCompleted: React.PropTypes.bool,
        showMandatoryActivityPopup: React.PropTypes.func
    },

  getDefaultProps: function () {
    return {
        ctrCls: "",
        canEdit: false,
        canEditSettings: false,
        isHostedModule:false,
        showUsageProgress: false,
        onReUpload: Utils.emptyFn,
        onDone: Utils.emptyFn,
        onEmbedOperation: Utils.emptyFn,
        canViewAnalytics: false,
        onViewAnalytics: Utils.emptyFn,
        selectedPageFromAnalytics: -1,
        shouldTrackAnalytics: true,
        isPinchZoomNeeded: true,
        isLearner: false,
        reUpload: false,
        isUploadCompleted: false,
        showMandatoryActivityPopup: Utils.emptyFn
    };
},

    getInitialState: function () {
        var activity = this.props.activity;
        return {
            canEdit: this.props.canEdit || false,
            viewState: this.props.viewState || 1, // 1 - thumbnail mode, 2 - page mode, 3 - selected page alone render
            currentPageNumber: 1,
            selectedPages: [],
            usageAnalyticsModel: new Skilltron.activity.model.ActivityItemsUsageAnalyticsModel({
                activityItemsCount: this.props.documentActivity.convertedPagesInfo.length,
                previousUsageAnalytics: this.props.documentActivity.usageAnalytics
            }),
            progressBar: null,
            isOffline: false,
            isFullScreen: false,
            pageTimestamp: new Date().valueOf(), //usage on page
            pinchZoomManager: null,
            pageCollection: new Skilltron.model.document.PageCollectionModel(this.props.documentActivity.convertedPagesInfo),
            toggleAllButtonState: 1, // 1 - Select All, 2 - Deselect All
            isDownloadable: this.props.documentActivity.isDownloadable,
            isMandatory: this.props.documentActivity.isMandatory,
            showSettings: false,
            estimatedDuration: activity ? activity.getAssessedDuration() * 60 : 0,
            showDeleteConfirmation: false,
            showReuploadConfirmation:false,
            reUploadStatus: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE,
            inactivityTimer: null,
            showEarlyCompletionWarning: false,
            showMarkAsCompletePopup: true,
            isMarkAsCompleted: false
        };
    },

  componentDidMount: function () {
    Skilltron.app.AppHelper.bind("corporateflow:activitySettingClicked", this.openSettings);
    if (this.props.shouldTrackAnalytics) {
      Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    }

    if (this.props.showUsageProgress === true) {
      var progressBar = new ProgressBar.Circle("#usage-progress", {
        color: "#33a356",
        strokeWidth: 15,
        trailColor: "#d8dedf",
        trailWidth: 15,
        duration: 500
      });
      this.setState({
        progressBar: progressBar
      });
    }

    if (Skilltron.app.NativeAppHelper.isNativeApp() && !Skilltron.app.NativeAppHelper.isiOSApp()) {
      this.checkNetworkState();
    }

    if (this.state.viewState === 2) {
      this.updateCurrentUsageAnalytics();
      this.initializePinchZoomManager();
    }

    if (this.props.viewState === 3) {
      this.initializePinchZoomManager();
    }

        if (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone()) {
            document.addEventListener("keydown", this.checkPressedKey, false);
            document.addEventListener('fullscreenchange', this.escapeKeyHandle);
        }
        if(this.props.activity?.isInProgress) {
          this.setupActivityTimeTracker();
        }
    },

    getScrollState: function () {
        if (this.state.viewState !== 1) {
            if (this.state.pinchZoomManager !== null) {
                var pinchZoomManager = this.state.pinchZoomManager;
                Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
                    x: parseInt(pinchZoomManager.getScrollLeft()),
                    y: parseInt(pinchZoomManager.getScrollTop()),
                    z: parseInt(pinchZoomManager.getScale())
                });
            }
        }
    },
    
  componentWillReceiveProps () {
    if (this.state.estimatedDuration === 0) {
      const duration = this.getEstimatedDurationOfActivity();
      this.setState({
        estimatedDuration: duration
      })
    }
  },

  getEstimatedDurationAsMins: function () {
    var estimatedDuration = this.state.estimatedDuration;
    return estimatedDuration / 60;
  },

  getEstimatedDurationOfActivity: function () {
    return this.props.activity?.getAssessedDuration() * 60;
  },

  openSettings: function (isAssignmentActivity) {
    if (!isAssignmentActivity) {
      this.setState({
        showSettings: true
      });
    }
  },

  hideSettings: function () {
    const duration = this.props.activity.getAssessedDuration();        
    this.setState({
        showSettings: false,
        estimatedDuration: duration * 60
    }, function () {
        Skilltron.app.AppHelper.fire("corporateflow:onActivitySettingClose", this);
    });
},

  checkNetworkState: function () {
    var me = this;
    Skilltron.app.ConnectivityHelper.checkServerAccess(Utils.emptyFn, function () {
        me.setState({
            isOffline: true
        });
    });
},

  setScrollState: function (scrollState) {
    var pinchZoomManager = this.state.pinchZoomManager;
    if (this.state.viewState === 2 && !this.props.documentActivity.isComplete && scrollState && pinchZoomManager) {
      pinchZoomManager.setScrollPosition(scrollState.x, scrollState.y, scrollState.z);
      this.updateState();
    }
  },

  componentWillUnmount: function () {
        if (this.state.inactivityTimer) {
          clearTimeout(this.state.inactivityTimer)
        }
        this.cleanupActivityTimeTracker();

        Skilltron.app.AppHelper.unbind("corporateflow:activitySettingClicked", this.openSettings);
        if (this.props.shouldTrackAnalytics) {
            Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
        }
        if (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone()) {
            document.removeEventListener("keydown", this.checkPressedKey, false);
            document.removeEventListener('fullscreenchange', this.escapeKeyHandle);
        }
  },

  componentDidUpdate: function () {
    if (this.props.showUsageProgress !== true) {
      return;
    }

  var completionPercentage = this.state.usageAnalyticsModel.getUsageCompletionPercentage(true);
    if (this.props.documentActivity.isComplete || completionPercentage === 100) {
      this.state.progressBar.animate(1, {
        duration: 250,
        step: function (state, circle) {
          circle.setText("");
      }
      });
    } else if (completionPercentage < 100) {
      var fraction = completionPercentage / 100;
      this.state.progressBar.animate(fraction, {
        duration: 500,
        step: function (state, circle) {
          // circle.setText("{0}%".format((circle.value() * 100).toFixed(0)));
      },
      });
    }
  },
  
  makeFullScreen: function () {
    var element = this.refs.pageItemsListing;
    if (screenfull.enabled) {
      screenfull.request(element);
      this.setState({
        isFullScreen: true
      });
      this.refs.pageItemsList.focus();
    }

  },

  escapeKeyHandle: function () {
    if (!document.webkitIsFullScreen && !document.mozFullScreen && !document.msFullscreenElement) {
      this.exitFullScreen();
    }
  },

  exitFullScreen: function () {
    if (screenfull.enabled) {
      screenfull.exit();
      this.setState({
        isFullScreen: false
      });
    }

  },


  checkPressedKey: function (e) {
    e = e || window.event;
    if (e.keyCode === 37) { // Returns true if left arrow is pressed
        if (this.state.isFullScreen && screenfull.enabled) {
            this.navigateToPreviousPage();
        }
    }
    else if (e.keyCode === 39) { // Returns true if right arrow is pressed
        if (this.state.isFullScreen && screenfull.enabled) {
            this.navigateToNextPage();
        }
    }

},

renderBanner: function () {
        return (
            <DisprzBanner
                uniqueId={1739219693366}
                content={S.getLocaleText("DocumentViewer.mandatoryCompletionMessage")}
                ctrCls={"mandatoryDefaultBanner"}
            />
        );
  },

  acknowledgeMarkAsCompletePopup: function() {
    this.setState({
        showMarkAsCompletePopup: false
    });
     this.setupActivityTimeTracker();
  },

render: function () {
        var isThumbnail = this.state.viewState === 1, pageItems = [],
            pageNoDiv = "", btnNumber = 1,
            pagesInfo = this.props.documentActivity.convertedPagesInfo,
            isMobileDevice = Heuristix.support.isTablet() || Heuristix.support.isMobilePhone(),
            isEmbedPending = this.props.canEdit && !this.props.documentActivity.isEmbedded;
        var isImage = Skilltron.model.FileProcessing.SupportedImageExtensions.contains(this.props.documentActivity.extension.toLowerCase());
        if (this.props.selectedPageFromAnalytics !== -1) {
            var pageInfo = pagesInfo[(this.props.selectedPageFromAnalytics - 1)];
            if (!isImage) {
                pageNoDiv = <div className="page-number"  data-dz-unique-id={`document-activity-page-number-1750670532338`}>{this.props.selectedPageFromAnalytics}</div>
            }
            var size = this.resizeToDisplay(pageInfo.pageSize);
            if (size.width !== pageInfo.pageSize.width || size.height !== pageInfo.pageSize.height) {
                this.state.pageCollection.setAlteredPageSize(this.props.selectedPageFromAnalytics, size);
            }


            var itemToRender = (
              <li key={this.props.selectedPageFromAnalytics} className="full-page"  data-dz-unique-id={`document-activity-page-item-1750670566458`}>
                  <div className="page-item" style={{width: size.width + "px", height: size.height + "px"}}>
                      <img className={"page-item-image {0}".format(isMobileDevice ? "not-clickable" : "")}
                           draggable="false" src={pageInfo.pageUrl}/>
                      {pageNoDiv}
                  </div>
              </li>);
          pageItems.push(itemToRender);

      } else {
          pagesInfo.forEach(function (pageInfo, i) {
              var itemToRender, pageNumber = i + 1, size,
                  keyValue = "{0}-{1}".format(this.state.viewState, pageNumber);
              if (!isImage) {
                  pageNoDiv = <div className="page-number"  data-dz-unique-id={`document-activity-page-number-1750670585764`}>{pageNumber}</div>
              }
              if (isThumbnail) {
                  size = new Heuristix.Size(pageInfo.previewSize);
                  if (Heuristix.support.isMobilePhone()) {
                      size.resizeTo(Math.ceil(size.width / 2), Math.ceil(size.height / 2));
                  }
                  var isPageSelected = this.state.selectedPages.indexOf(pageNumber) !== -1;
                  var pageReadIndicator = "";
                  if (this.props.showUsageProgress && (this.props.documentActivity.isComplete
                          || this.state.usageAnalyticsModel.isActivityItemComplete(pageNumber, true))) {
                      pageReadIndicator = <AppIcon ctrCls="page-read" iconCls="icon-correct"/>;
                  }

                  itemToRender = (
                      <li key={keyValue} style={{width: size.width + "px", height: size.height + "px"}}
                          className={"page-item page-item-thumbnail " + (isPageSelected ? "selected" : "")}
                          onClick={isEmbedPending ? this.toggleSelection : this.navigateToPage}
                          data-pagenumber={pageNumber}  data-dz-unique-id={`document-activity-page-item${i}-1750670599776`}>
                          <img className={"page-item-image {0}".format(isMobileDevice ? "not-clickable" : "")}
                               draggable="false" src={pageInfo.previewUrl}/>
                          {pageReadIndicator}
                          {pageNoDiv}
                      </li>);
              } else {
                  size = this.resizeToDisplay(pageInfo.pageSize);
                  if (size.width !== pageInfo.pageSize.width || size.height !== pageInfo.pageSize.height) {
                      this.state.pageCollection.setAlteredPageSize(pageNumber, size);
                  }

          // Using an li->div DOM structure to achieve display of 1 page-item per row, which is important to
          // track user engagement on individual document pages. Esp, on large desktops, multiple pages may be
          // shown side-by-side depending on the content, which makes engagement-tracking difficult.
          itemToRender = (
            <li key={keyValue} className="full-page"  data-dz-unique-id={`document-activity-page-item-1750670612996`}>
                <div className="page-item" style={{width: size.width + "px", height: size.height + "px"}}>
                    <img className={"page-item-image {0}".format(isMobileDevice ? "not-clickable" : "")}
                         draggable="false" src={pageInfo.pageUrl}/>
                    {pageNoDiv}
                </div>
            </li>);
    }
    pageItems.push(itemToRender);
}, this);
}

var headingText;
        if (this.state.viewState === 1) {
            if (isEmbedPending) {
                headingText = S.getLocaleText("documentActivityView.headingText");
            } else {
                headingText = S.getLocaleText("documentActivityView.headingThumbnails");
            }
        } else {
            headingText = S.getLocaleText("documentActivityView.headingPages").format(this.state.currentPageNumber, pagesInfo.length);
        }


        if (isImage) {
            headingText = this.props.documentActivity.activityName;
        }


        var thumbnailViewButton = (this.state.viewState === 1 || isImage) ? "" :
            <AppButton buttonCls="doc-thumbnails-button" buttonIconCls="icon-thumbnail"
                       clickHandler={this.gotoThumbnailMode} uniqueId={`document-activity-thumbnailsButton-1750670503389`}/>;


        var len = this.state.selectedPages.length,
            embedButtonLabel = S.getLocaleText("documentActivityView.learnerAnalyticsView.embedPages").format(len, len === 1 ? S.getLocaleText("common.page") : S.getLocaleText("common.pages"));


        var fullScreenViewHeader = (this.state.isFullScreen && screenfull.enabled) ?
            (<div className="viewer-heading">
                <div className="heading-text" data-dz-unique-id={`document-activity-heading-1750670627634`}>{headingText}</div>
                <AppButton clickHandler={this.exitFullScreen}
                           buttonIconCls="icon-close-delete"
                           uniqueId={`document-activity-close-delete-1750670471075`}
                           buttonCls="fullscreen-close-btn"/>
            </div>) : "";
        var buttonContainer = "", embedButtons = [], extraCls = "";


        if(this.props.isReopened && this.props.activity.isConsumed){
            embedButtons.push(<AppButton buttonLabel={S.getLocaleText("common.reupload")}
                                             buttonIconCls="icon-reupload"
                                             buttonCls="secondary-button reupload-activity-button hidden-xs"
                                             clickHandler={this.toggleReuploadConfirmation}
                                             uniqueId={`document-activity-reupload-1750670450680`}
                                             key={"doc-btn-{0}".format(btnNumber++)}/>);
        }
        if (this.props.canEdit) {
            if (!this.props.documentActivity.isEmbedded) {
                if (this.state.toggleAllButtonState === 1) {
                    embedButtons.push(<AppButton
                        buttonLabel="documentActivityView.learnerAnalyticsView.selectAllPagesButtonLabel"
                        buttonIconCls="icon-select-all" key={"doc-btn-{0}".format(btnNumber++)}
                        clickHandler={this.toggleAllSelection} uniqueId={`document-activity-select-all-1750670434226`}/>);
                } else {
                    embedButtons.push(<AppButton
                        buttonLabel="documentActivityView.learnerAnalyticsView.deselectAllPagesButtonLabel"
                        buttonIconCls="icon-deselect-all"
                        key={"doc-btn-{0}".format(btnNumber++)}
                        clickHandler={this.toggleAllSelection} uniqueId={`document-activity-deselect-all-1750670420113`}/>);
                }
                embedButtons.push(<AppButton buttonLabel={embedButtonLabel}
                                             clickHandler={this.proceedToEmbedSelectedPages}
                                             buttonCls="action" buttonIconCls="icon-embed"
                                             key={"doc-btn-{0}".format(btnNumber++)} disabled={len === 0} uniqueId={`document-activity-action-1750670400181`}/>);


            } else if (this.props.documentActivity.isEmbedded && this.props.activity && !this.props.activity.isConsumed) {
                embedButtons.push(<AppButton buttonLabel={S.getLocaleText("common.reupload")}
                                             buttonIconCls="icon-reupload"
                                             buttonCls="secondary-button reupload-activity-button hidden-xs hidden-sm hidden-md"
                                             clickHandler={this.toggleReuploadConfirmation}
                                             key={"doc-btn-{0}".format(btnNumber++)} uniqueId={`document-activity-reupload-1750670368657`}/>);
                if (this.props.user.isMultiContentLanguageEnabled()) {
                    embedButtons.push(<AppButton key={"doc-btn-{0}".format(btnNumber++)} buttonLabel="common.delete"
                                                 buttonIconCls="icon-reupload"
                                                 buttonCls="secondary-button reupload-activity-button hidden-xs hidden-sm shidden-md secondary-button"
                                                 clickHandler={this.showDeleteConfirmation} uniqueId={`document-activity-delete-1750670351756`}/>)
                }
            }
        }
        if (((this.props.activity && this.props.activity.isDownloadable) || this.props.canEditSettings) && !this.state.isOffline &&
            this.props.documentActivity.isEmbedded && Skilltron.app.SimpleFileHelper.isDownloadSupported() && !Skilltron.app.AppHelper.isInitialCreationMode()) {
            embedButtons.push(<AppButton
                buttonLabel={this.state.isDownloading ? "common.downloading" : "common.download"}
                buttonIconCls="icon-save"
                buttonCls="secondary-button download-activity-button"
                clickHandler={this.downloadDocument}
                key={"doc-btn-{0}".format(btnNumber++)} uniqueId={`document-activity-download-1750670311165`}/>);
        }
        if (this.props.documentActivity.isEmbedded) {
            var doneLabel = (this.props.isLearner) ? S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel") : S.getLocaleText("common.saveButton");
            var isLastPage = this.state.currentPageNumber === pagesInfo.length
            embedButtons.push(<AppButton buttonLabel={doneLabel} buttonIconCls="icon-okay"
                                         clickHandler={this.handleMarkAsComplete}
                                         disabled={this.props.isLearner ? this.props.documentActivity.isComplete || !(this.state.usageAnalyticsModel.isUsageAlreadyComplete() || this.state.usageAnalyticsModel.isUsageComplete()) : false}
                                         key={"doc-btn-{0}".format(btnNumber++)} uniqueId={`document-activity-done-1750670311157`}/>);
        }
        if (this.state.viewState === 2 && screenfull.enabled) {
            embedButtons.push(
                <AppButton buttonLabel="common.fullscreen" buttonCls="secondary-button hidden-xs"
                           buttonIconCls="icon-importnexport"
                           key={"doc-btn-{0}".format(btnNumber++)}
                           clickHandler={this.makeFullScreen} uniqueId={`document-activity-fullscreen-1750670269757`}/>)
        }
        if (embedButtons.length > 0) {
            extraCls = "include-embed-buttons";
            buttonContainer = (
                    <div className={`text-center buttons-ctr ${this.props.isLearner ? 'ctr-left' : ''}`}>
                       {this.props.isLearner && <div className='mandatory-msg'data-dz-unique-id={`document-activity-mandatory-msg-1750670645108`}>
                            {this.renderBanner()}
                        </div>
                       }
                       {embedButtons}
                    </div>);
        }


        var headingExtraCls = "", completionIndicator = "";
        if (this.props.showUsageProgress !== true || this.state.usageAnalyticsModel.hasUsageBegun()) {
            headingExtraCls += " hide";
        }
        if (this.props.documentActivity.isComplete || this.state.usageAnalyticsModel.isUsageComplete()) {
            completionIndicator = <AppIcon ctrCls="completed" iconCls="icon-correct"/>;
        }


        var listKey = "{0}".format(this.state.viewState);


        var headerContainer = "";
        if (this.props.selectedPageFromAnalytics == -1) {
            headerContainer = (<div className="viewer-heading">
                <div className="heading-text"  data-dz-unique-id={`document-activity-heading-text-1750670687075`}>{headingText}</div>
                {thumbnailViewButton}
                <div className={"progress-box " + headingExtraCls}>
                    {completionIndicator}
                    <div id="usage-progress"  data-dz-unique-id={`document-activity-usage-progress-1750670704491`}/>
                </div>
            </div>);
        }
        var toFocus = {tabIndex: -1};
        return (
            <div className={this.props.ctrCls + " document-activity-viewer document-type " + extraCls} data-dz-unique-id={`document-activity-viewer-1750670717784`}>
                {headerContainer}
                <div
                    className={"page-items-listing-ctr {0}".format(this.state.isFullScreen && screenfull.enabled ? 'page-items-fullscreen-listing-ctr ' : '')}
                    ref="pageItemsListing">
                    {fullScreenViewHeader}
                    <ul ref="pageItemsList"
                        className={"page-items-listing {0}".format(this.state.isFullScreen && screenfull.enabled ? 'page-items-fullscreen-listing ' : '') + (this.state.viewState === 1 ? "thumbnails" : "pages") + (!Heuristix.support.isTablet() && !Heuristix.support.isMobilePhone() ? " browser-scrolling" : "")}
                        key={listKey} onScroll={isMobileDevice ? Utils.emptyFn : this.updateState} {...toFocus} data-dz-unique-id={`document-activity-page-items-list-1750670733993`}>
                        {pageItems}
          </ul>
          </div>
                {buttonContainer}
                {this.checkAndRenderActivitySettings()}
                {this.checkAndRenderDeleteConfirmation()}
                {SkilltronUI.view.ActivityAssetReuploadHelper.renderReuploadConfirmation(this.state.showReuploadConfirmation,this.toggleReuploadConfirmation,this.props.onReUpload)}
                {!this.state.reUploadStatus
                    && this.props.isUploadCompleted
                    && SkilltronUI.view.ActivityAssetReuploadHelper.activityStatusAlert(SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.SUCCESS,this.onClosePopup)}
                {this.state.showEarlyCompletionWarning && this.checkAndRenderEarlyCompletionWarning()}
                {this.state.showMarkAsCompletePopup 
                  && this.props.isLearner 
                  && !this.props.documentActivity.isComplete && !this.props.activity?.isInProgress &&  <MarkAsCompletePopup onAcknowledge={this.acknowledgeMarkAsCompletePopup}
              />}
            </div>
        );
    },

  onClosePopup(){
    this.setState({
      reUploadStatus:true
    })
  },

  initializePinchZoomManager: function () {
    if (!this.props.isPinchZoomNeeded) {
        return;
    }
    var listContainer = this.refs.pageItemsListing, pinchZoomManager;
    if (Heuristix.support.isTablet() || Heuristix.support.isMobilePhone()) {
        pinchZoomManager = new IScroll(listContainer, { // Using IScroll on mobile devices for pinch-zoom capability.
            zoom: true,
            scrollX: true,
            scrollY: true,
            scrollbars: true,
            mouseWheel: true,
            disableMouse: false, // https://github.com/cubiq/iscroll/issues/1100#issuecomment-266705317
            disablePointer: true, // added this properties based on the above link
            disableTouch: false // as a temporary fix for chrome 55 in mobile devices.
        });
        pinchZoomManager.on("scrollEnd", this.updateState);
        pinchZoomManager.getScrollTop = function () {
            return -this.y; // IScroll.y is negative when scrolling down a list
        };
        pinchZoomManager.getScrollLeft = function () {
            return -this.x;  // IScroll.x is negative when scrolling
        };
        pinchZoomManager.getScale = function () { // Used when pinch-zoomed on mobile
            return this.scale;
        };

      pinchZoomManager.setScrollPosition = function (x, y, z) {
        if (x !== null && y != null && z != null) {
          this.zoom(z, -x, -y);
          this.scrollBy(-x, -y);
        }
      };
    } else {
      var listElement = listContainer.querySelector("ul");
      if (!listElement.classList.contains("browser-scrolling")) {
        listElement.classList.add("browser-scrolling");
      }
      pinchZoomManager = { // Creating an Scroll Emulator for Desktop OOTB scroll management
        scrollToElement: function (element) {
          element.scrollIntoView();
      },
      getScrollTop: function () {
          return listElement.scrollTop;
      },

      getScrollLeft: function () {
          return listElement.scrollLeft;
      },

      getScale: function () {
          return 1; // No scaling on Desktop
      },
      setScrollPosition: function (x, y, z) {
          listElement.scrollTop = y;
      },
      destroy: Utils.emptyFn
  };
}

this.setState({
  pinchZoomManager: pinchZoomManager
}, function () {
  // Find li element inside the listing at position of currentPageNumber and scroll it into view
  var pageItemToFocus = listContainer.querySelector("li.full-page:nth-child({0})".format(this.state.currentPageNumber));
  this.state.pinchZoomManager.scrollToElement(pageItemToFocus, 1000, 0, -10);
});
  },

  gotoThumbnailMode: function () {
    if (this.state.pinchZoomManager) {
      this.state.pinchZoomManager.destroy();
    }


    this.updateCurrentUsageAnalytics();
    this.setState({
      usageAnalyticsModel: this.state.usageAnalyticsModel,
      viewState: 1,
      currentPageNumber: 1,
      pinchZoomManager: null
    });
  },
  checkAndRenderDeleteConfirmation: function () {
    var deleteConfirmation = "";
    if (this.state.showDeleteConfirmation) {
        var contentLanguage = Skilltron.app.AppHelper.getLanguageOptions().find(function (language) {
            return language.lang === this.props.activity.contentLanguage;
        }, this);
        var deleteConfirmationMessage = contentLanguage && this.props.user.isMultiContentLanguageEnabled() ? S.getLocaleText("documentActivityView.learnerAnalyticsView.deletelangdocument").format(contentLanguage.display) : S.getLocaleText("documentActivityView.learnerAnalyticsView.deletedocument");
        deleteConfirmation = (
            <SkilltronUI.util.LocalizedOverlay
                ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert onSubmit={this.deleteVideo}
                                                                 messageText={deleteConfirmationMessage}
                                                                 onCancel={this.cancelDelete}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 yesButtonText={S.getLocaleText("common.okayButton")}
                />
            </SkilltronUI.util.LocalizedOverlay>);
    }
    return deleteConfirmation;
},

  showDeleteConfirmation: function () {
    this.setState({
      showDeleteConfirmation: true
    });
  },

  toggleReuploadConfirmation: function() {
    if(this.props.isReopened && this.props.activity.isConsumed){
      if(this.state.showReuploadConfirmation){
        Skilltron.app.AppHelper.fire("corporateflow:onActivitySave", this);
      }
      this.setState({
        showReuploadConfirmation: !this.state.showReuploadConfirmation
      })
    }
    else{
      this.props.onReUpload();
    }
  },

  cancelDelete: function () {
    this.setState({
      showDeleteConfirmation: false,
    });
  },

  deleteVideo: function () {
    var me = this;
    this.setState({
        showDeleteConfirmation: false
    }, function () {
        Skilltron.app.AppHelper.fire("corporateflow:onActivityDelete", me);
    });
},

    navigateToPage: function (e) {
        var selectedPage = parseInt(e.currentTarget.getAttribute("data-pagenumber"));
        
        this.setState({
            viewState: 2,
            pageTimestamp: new Date().valueOf(),
            currentPageNumber: selectedPage
        }, function () {
            // Update usage on the page, that the user navigated to
            this.updateCurrentUsageAnalytics();
            this.initializePinchZoomManager();
        });
    },

    navigateToNextPage: function (e) {
        if (this.props.documentActivity.convertedPagesInfo.length > this.state.currentPageNumber) {
            var selectedPage = this.state.currentPageNumber + 1;

            this.setState({
                viewState: 2,
                pageTimestamp: new Date().valueOf(),
                currentPageNumber: selectedPage
            }, function () {
                // Update usage on the page, that the user navigated to
                this.updateCurrentUsageAnalytics();
                this.initializePinchZoomManager();
            });
        }
    },

    navigateToPreviousPage: function (e) {
        if (this.state.currentPageNumber > 1) {
            var selectedPage = this.state.currentPageNumber - 1;

            this.setState({
                viewState: 2,
                pageTimestamp: new Date().valueOf(),
                currentPageNumber: selectedPage
            }, function () {
                // Update usage on the page, that the user navigated to
                this.updateCurrentUsageAnalytics();
                this.initializePinchZoomManager();
            });
        }
    },

  updateState: function () {
    if (this.state.viewState === 1) { // Nothing to be done in thumbnail view
      return;
    }
    var listContainer = this.refs.pageItemsListing,
      dimensions = listContainer.getBoundingClientRect(),
      normalizedTopPosition = Math.ceil(this.state.pinchZoomManager?.getScrollTop() / this.state.pinchZoomManager?.getScale());

  var mostVisiblePage = this.state.pageCollection.getMostVisiblePageWithinArea({
      position: new Heuristix.Point(0, normalizedTopPosition),
      size: new Heuristix.Size(dimensions)
    });

    if (mostVisiblePage !== this.state.currentPageNumber) {
      var me = this;
      this.updateCurrentUsageAnalytics();  // Update usage on the page before changing 
      this.setState({
          currentPageNumber: mostVisiblePage
      }, function () {
          me.updateCurrentUsageAnalytics(); // Update usage on the changed page 
      });
  }
},

  updateCurrentUsageAnalytics: function (onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;

        var usageAnalyticsModel = this.state.usageAnalyticsModel;
        if (this.state.viewState === 1) {
            // Nothing specific to do here
        } else {
            var now = new Date().valueOf();
            var totalTimeSpent = this.handleTimeTrackingOnSubmit();
              
              if(this.state.pageTimestamp !== null){
                const timeSpent = Math.max(now - this.state.pageTimestamp, 0);
                usageAnalyticsModel.updateCurrentUsageAnalytics(this.state.currentPageNumber,timeSpent);
              }
            
            this.setState({
                usageAnalyticsModel: usageAnalyticsModel,
                pageTimestamp: this.state.isTracking ? now : null
            });
        }

        // Trigger the callback with usage analytics data
        onUpdate({
            metaData: JSON.stringify(usageAnalyticsModel.getCurrentUsageAnalytics()),
            markComplete: !this.props.documentActivity.isComplete &&
            (usageAnalyticsModel.isUsageAlreadyComplete() || usageAnalyticsModel.isUsageComplete()) && this.state.isMarkAsCompleted,
            actualTimeSpent: totalTimeSpent
        });
  },

  onResumeTracking: function(resumeTime) {
    if(!this.state.isTracking){
    this.setState({pageTimestamp: resumeTime})
    }
  },

  onPauseTracking: function(pauseTime) {
    if(this.state.isTracking){
    var pageTimeSpent = Math.max(pauseTime - this.state.pageTimestamp,0); 
    this.state.usageAnalyticsModel.updateCurrentUsageAnalytics(
            this.state.currentPageNumber,
            pageTimeSpent
    );
    this.setState({pageTimestamp: null});
  }
  },

  toggleSelection: function (e) {
    var pageClicked = parseInt(e.currentTarget.getAttribute("data-pagenumber")),
      selectedPages = this.state.selectedPages;


    var positionInSelectedPages = selectedPages.indexOf(pageClicked);
    if (positionInSelectedPages !== -1) {
      selectedPages.splice(positionInSelectedPages, 1);
    } else {
      selectedPages.push(pageClicked);
    }

    this.setState({
      viewState: 1,
      selectedPages: selectedPages
    });
  },

    toggleAllSelection: function () {
    if (this.state.toggleAllButtonState === 1) {
      var allSelectedPages = [];
      for (var i = 1, len = this.props.documentActivity.convertedPagesInfo.length; i <= len; i++) {
        allSelectedPages.push(i);
      }
      this.setState({
        viewState: 1,
        selectedPages: allSelectedPages,
        toggleAllButtonState: 2
      });
    } else {
      this.setState({
        viewState: 1,
        selectedPages: [],
        toggleAllButtonState: 1
      });
    }
  },

  proceedToEmbedSelectedPages: function () {
    if (this.props.onEmbedOperation) {
        var selection = [].concat(this.state.selectedPages);
        selection.sort(function (a, b) {
            return a - b;
        }); // Order in increasing order of numbers
        this.props.onEmbedOperation(selection);
    }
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

  downloadDocument: function (e) {
    e.stopPropagation();
    var me = this;
    var userContext = this.props.isLearner ?  Skilltron.app.AppHelper.UserContexts.LEARNER :  Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
    me.setState({isDownloading: true});
    var getDocumentUrl = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/activity/downloadActivity/{0}?isHostedModule=${this.props.isHostedModule}&moduleId=${this.props.moduleId}&userContext=${userContext}`
        .format(this.props.documentActivity.activityId)),
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        callback: function (data) {
            me.setState({isDownloading: false});
            var documentUrlObj = JSON.parse(data);
            if(documentUrlObj.sharedAccessUrl){
                Skilltron.app.SimpleFileHelper.downloadUrlAsFile(documentUrlObj.sharedAccessUrl);
            }
            else{
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.genericErrorMessage")});
            }
        }
    });
    getDocumentUrl.submitRequest({
        errorHandler: function (status, statusText, responseText) {
            me.setState({isDownloading: false});
            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.genericErrorMessage")});
        }
    });
},

  updateDownloadState: function (state) {
    this.setState({
      isDownloadable: !state
    });
  },

  updateEstimatedDuration: function (e) {
    var duration = e.currentTarget.value;
    if (duration < 0) return;
    this.setState({
      estimatedDuration: this.getEstimatedDurationAsSecs(parseInt(duration))
    });
  },

  getEstimatedDurationAsSecs: function (value) {
    return value * 60;
  },

  onDone: function () {
        if (!this.props.isLearner) {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.saveInProgress")});
            setTimeout(function () {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onDone(me.state.estimatedDuration, me.state.isMandatory, me.state.isDownloadable);
                var estimatedDuration = me.state.estimatedDuration > 0 ? me.state.estimatedDuration : me.props.activity.getAssessedDuration() * 60;
                me.props.activity.setEstimatedDuration(estimatedDuration);
            }, 2000);
        } else {
            this.props.onDone();
        }
  },

  updateMandatoryState: function (state) {
        this.setState({
            isMandatory: !state
        });
  },

  handleMarkAsComplete: function () {
     let now = new Date().valueOf();
     let totalTimeSpent = this.handleTimeTrackingOnSubmit();
     const shouldShowEarlyCompletionWarning = checkActivityEarlyCompletion(this.state.estimatedDuration, this.props.documentActivity?.cumulativeTimeSpent ,totalTimeSpent); 

    if (this.props.isLearner && shouldShowEarlyCompletionWarning) {
          this.setState({
            showEarlyCompletionWarning: true,
            pageTimestamp: now,
          });
    } 
    else {
          this.setState({
            isMarkAsCompleted: true
          }, () => {
          this.onDone();
          })
        }
  },
 
  cancelEarlyCompletion: function() {
        this.setState({
        showEarlyCompletionWarning: false
        });
  },

  confirmEarlyCompletion: function() {
      this.setState({
        showEarlyCompletionWarning: false, 
        isMarkAsCompleted: true
      }, () => this.onDone());
  },
 
  checkAndRenderEarlyCompletionWarning: function() {
        return (
             <EarlyCompletionWarningPopup
                onConfirm={this.confirmEarlyCompletion}
                onCancel={this.cancelEarlyCompletion}
            />
            );
  },

  checkAndRenderActivitySettings: function () {
    var activitySettings = "";
    if (this.state.showSettings) {
      var estimatedDurationAsMins = this.getEstimatedDurationAsMins()
      activitySettings = (
        <div className={"activity-setting-overlay document-setting setting-overlay"}>
          <div className={"col-xs-4 advance-setting-alert user-alert activity-settings-container"}>
            <div className={"popup-heading"}>
              <div className={"heading-text"}>
                {S.getLocaleText("common.settings")}
                <span className={"applicable-warning"}>
                  {S.getLocaleText("documentActivityView.learnerAnalyticsView.applicablewarning")}
                </span>
              </div>
            </div>
            <div className={"setting-container"}>
              <div className={"control-heading"}>
                {S.getLocaleText("documentActivityView.learnerAnalyticsView.durationofactivity")}
              </div>
              <div className="input-with-units">
                <input
                  type="number"
                  className="estimated-duration data-input-form"
                  value={estimatedDurationAsMins}
                  onChange={this.updateEstimatedDuration}
                  min={1}
                />
                <div className="units-text">{S.getLocaleText("common.minutes")}</div>
              </div>
              <SkilltronUI.util.Checkbox
                checkBoxLabel={S.getLocaleText("documentActivityView.learnerAnalyticsView.allowDownload")}
                onCheckboxChange={this.updateDownloadState}
                checked={this.state.isDownloadable}
                cls={"setting-row lock-settings"}
              />
              <SkilltronUI.util.Checkbox
                checkBoxLabel={S.getLocaleText("common.mandatory")}
                onCheckboxChange={this.updateMandatoryState}
                disabled={!this.props.canEditSettings}
                checked={this.state.isMandatory}
                cls={"setting-row mandatory-setting"}
              />
            </div>
            <div className={"button-container"}>
              <AppButton
                buttonCls={"close-icon secondary-button"}
                buttonLabel={"common.cancelButton"}
                clickHandler={this.hideSettings}
                uniqueId={`document-activity-cancelButton-1750670256541`}
              />
              <AppButton
                buttonCls={"close-icon"}
                buttonLabel={"common.saveButton"}
                disabled={!this.props.canEditSettings || !estimatedDurationAsMins}
                clickHandler={this.saveActivitySettings}
                uniqueId={`document-activity-saveButton-1750670221167`}
              />
            </div>
          </div>
        </div>
      )
    }
    return activitySettings;
  },

  saveActivitySettings: function () {
    var me = this;
    var activityDataToUpdate = Utils.extend({}, this.props.activity);
    activityDataToUpdate.isMandatory = this.state.isMandatory;
    var settingObject = {
        activityId: this.props.activity.activityId,
        isDownloadable: this.state.isDownloadable,
        isMandatory: this.state.isMandatory,
        estimatedDuration: me.state.estimatedDuration > 0 ? me.state.estimatedDuration : me.props.activity.getAssessedDuration() * 60
    };
    Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("videoActivityView.flowPlayerViewer.updateSettingsInProgress")});
    var saveActivitySettingsRequest = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivitySettings"),
      parameterString: JSON.stringify(settingObject),
      callback: function () {
        Skilltron.app.AppHelper.fire("corporateflow:onSelectedActivityUpdate", activityDataToUpdate);
        Skilltron.app.AppHelper.hideLoadingMask();
        me.hideSettings();
        me.setState({
            estimatedDuration: settingObject.estimatedDuration,
            isMandatory: settingObject.isMandatory,
            isDownloadable: settingObject.isDownloadable
        })
        me.props.onDone(settingObject.estimatedDuration, settingObject.isMandatory, settingObject.isDownloadable);
    }
});
saveActivitySettingsRequest.submitRequest({
  errorHandler: function(errorCode,errorText,responseText){
      var response = JSON.parse(responseText);
      if(response.errorCode == "NON_MANDATORY_UPDATE_NOT_ALLOWED"){
          Skilltron.app.AppHelper.hideLoadingMask();
          me.hideSettings();
          var {activity, showMandatoryActivityPopup} = me.props;
          me.setState({
              estimatedDuration: activity.estimatedDuration,
              isMandatory: activity.isMandatory,
              isDownloadable: activity.isDownloadable
          })
          showMandatoryActivityPopup();
      }
  }
});
},


});



