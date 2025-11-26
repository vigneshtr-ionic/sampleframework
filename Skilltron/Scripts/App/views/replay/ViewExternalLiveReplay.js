Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.live");
//This component is used to view replay/video for zoom session. We can use this same component for MSTeams when that provider giving support for downloading replay url
SkilltronUI.view.live.ViewExternalReplay = React.createClass({
    mixins: [SkilltronUI.mixin.LiveModuleActiveMixin],
    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        moduleId:React.PropTypes.number
    },
    getInitialState: function () {
      return{
          isJoinedInBrowser: true,
          isExternalCompnentLoaded: false,
      }
    },

    componentDidMount: function () {
        //generate sessionId
        var me = this;
        this.initializeTimer();
        Skilltron.app.AppImportHelper
            .importApp("disprz-video-player")
            .then(function (lib) {
                var props = {
                    moduleId:me.props.moduleId,
                    accessToken:Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                };
                props.onCloseSession = function () {
                    me.closeModule();

                }
                //micro app default method is CreateApp which accepts
                //node and props as parameters
                var unloadMicroApp = lib.default(me.refs.liveEngagement, props);
                me.setState({
                    isExternalCompnentLoaded: true,
                    unloadMicroApp: unloadMicroApp
                })
            })
            .catch(function (err) {
                console.error(err);
                throw 'Error while rendering micro app';
            });

    },

    componentWillUnmount: function () {
        if (this.updateAnalyticsTimer) {
            this.updateAnalyticsTimer.kill();
        }
        this.state.unloadMicroApp();
    },

    render: function () {
        return (
            <div className={"disprz-live-view"} ref={"liveEngagement"}>
                <SkilltronUI.util.BackNavigationControl ref={"backNavigationRef"} onBack={this.closeModule}/>
                {
                    !this.state.isExternalCompnentLoaded
                        ? (
                            <div className={"loading-container"}>
                                <div className={"spinner"}></div>
                                <span>{S.getLocaleText("common.loading")}</span>
                            </div>
                        )
                        : (null)
                }
            </div>
        )
    },

    closeModule: function () {
        if (this.props.isInstructor) {
            Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, this.props.moduleId));
        }
        else {
            this.refs.backNavigationRef.goBack();
        }
    },
});
