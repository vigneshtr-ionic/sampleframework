
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ExternalPageView = React.createClass({
    mixins: [  SkilltronUI.mixin.ProgressExportMixinForMicroService],
    propTypes: {
        pageUrl: React.PropTypes.string,
        user: React.PropTypes.object,
        onMessageReceive: React.PropTypes.func,
        toHandleReportDownload:React.PropTypes.bool,
        ctrCls:React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            onMessageReceive: Utils.emptyFn,
            toHandleReportDownload:false,
            uniqueId: ""
        };
    },

    componentDidMount: function () {
        this.messageEvent = Utils.bindFunction(this.getPostMessage, this);
        window.addEventListener("message", this.messageEvent);
        if(this.props.toHandleReportDownload){
            Skilltron.app.AppHelper.bind("corporateflow:operationStart", this.onReportDownloadStart, this);
            Skilltron.app.AppHelper.bind("corporateflow:operationEnd", this.onReportDownloadComplete, this);
        }
    },

    componentWillUnmount: function () {
        window.removeEventListener("message", this.messageEvent);
        if(this.props.toHandleReportDownload){
            Skilltron.app.AppHelper.unbind("corporateflow:operationStart", this.onReportDownloadStart, this);
            Skilltron.app.AppHelper.unbind("corporateflow:operationEnd", this.onReportDownloadComplete, this);
        }
    },

    getPostMessage: function (event) {
        if (event.data) {
            var data = event.data;
            var externalPageIFrame = this.refs.externalpage;
            if (data.type === "access-token-request") {
                if (externalPageIFrame) {
                    externalPageIFrame.contentWindow.postMessage({
                        type: "access-token-response",
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                    }, this.props.pageUrl);
                }
            }
            else if (data.type === "get-workflow-configuration") {
                if (externalPageIFrame) {
                    externalPageIFrame.contentWindow.postMessage({
                        type: "get-workflow-config-response",
                        workflowConfig: this.props.user.getWorkflowConfig(),
                        metricsMicroServiceAPIUrl: Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl("")
                    }, this.props.pageUrl);
                }
            }
            else if(data.type === "reportview-download"){
                var message = event.data.msg;
                if(message.request && message.request.urlWithParams){
                    this.getExcelExport(message.request);
                }

            }
            this.props.onMessageReceive(data);
        }
    },

    sendMessage: function (dataToSend) {
        dataToSend = dataToSend || {};
        var externalPageIFrame = this.refs.externalpage;
        if (externalPageIFrame) {
            externalPageIFrame.contentWindow.postMessage(JSON.parse(JSON.stringify(dataToSend)), this.props.pageUrl);
        }
    },
    onReportDownloadStart:function () {
        Skilltron.app.AppHelper.setExportInProgress(true);
        var externalPageIFrame = this.refs.externalpage;
        if (externalPageIFrame) {
            externalPageIFrame.contentWindow.postMessage({
                type: "report-download-progress",
                msg:{status:true}
            }, this.props.pageUrl);
        }
    },
    onReportDownloadComplete:function () {
        Skilltron.app.AppHelper.setExportInProgress(false);
        var externalPageIFrame = this.refs.externalpage;
        if (externalPageIFrame) {
            externalPageIFrame.contentWindow.postMessage({
                type: "report-download-progress",
                msg:{status:false}
            }, this.props.pageUrl);
        }
    },
    render: function () {
        return <iframe className={"external-page-frame {0}".format(this.props.ctrCls || "")} onClick={this.preventExternalEvents} ref={"externalpage"} src={this.props.pageUrl} allowFullScreen
         data-dz-unique-id={this.props.uniqueId ? `external-page-1750050707995-${this.props.uniqueId}` : undefined}
        />
    },

    preventExternalEvents: function (e) {
        e.preventDefault();
    }
});