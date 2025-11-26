import React, {Component, PropTypes} from "react";


class UserReporteesView extends Component{
    constructor(props) {
        super(props);

        this.fetchCount = 25;

        this.state = {
            offset: 0,
            isTruncated: false,
            reporteeData: [],
            isLoading: true,
            isFetching: true
        }
    }

    componentDidMount(){
        this.getReportees();
    }

    getReportees = () => {
        const apiUrl = this.getUrlWithParams("api/users/currentuser/managertypes/1/reportees");
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: response => {
                const { reporteeData, offset } = this.state;

                let responseData = JSON.parse(response);
                let reportees = [...reporteeData, ...responseData.data];

                this.setState({
                    offset: offset + this.fetchCount,
                    isTruncated: responseData?.isTruncated,
                    reporteeData: reportees,
                    isLoading: false,
                    isFetching: false
                })
            }
        }).submitRequest();
    }

    getUrlWithParams = (baseUrl) =>{
        const { offset } = this.state;
        const { mappedOn } = this.props;

        return `${baseUrl}?Offset=${offset}&FetchCount=${this.fetchCount}&MappedOn=${mappedOn}&TimezoneOffsetInMins=${new Date().getTimezoneOffset()}`
    }


    getPaginatedReport = () =>{
        const { isTruncated, isFetching } = this.state;
        if(!isFetching && isTruncated){
            this.setState({
                isFetching: true
            }, () =>{
                this.getReportees();
            })
        }
    }

    renderCloseIcon = () =>{
        const { onClose } = this.props;

        return(
            <div className="close-icon" onClick={onClose}>
                <AppIcon
                    iconCls="icon-close"
                    isNewIcon={true}/>
            </div>
        )
    }

    renderTopContent = () =>{
        const { title } = this.props;

        return(
            <div className="header-content">
                <span>{title}</span>
            </div>
        )
    }

    getReporteeColumns = () =>{
        return [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "align-left date-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "align-left remove-width",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            }
        ]
    }

    renderWidgetContent = () => {
        const { isLoading, reporteeData} = this.state;
        return(
            <div className={"widget-content {0}".format(isLoading ? "loading" : "")} onScroll={this.getPaginatedReport}>
                <SkilltronUI.util.SearchWidgetV2
                                    nonSelectable={true}
                                    isProcessing={isLoading}
                                    rowsData={reporteeData}
                                    columns={this.getReporteeColumns()}
                                    identifierColumn={"userId"}
                                    ctrCls="widget-container full-height"
                                    editable={false}
                                    deletable={false}
                                    searchable={false}
                                    hideBottomButtons={true} />
            </div>
        )
    }

    render () {
        return (
            <div className="user-reportee-overlay">
                {this.renderCloseIcon()}
                {this.renderTopContent()}
                {this.renderWidgetContent()}
            </div>
        )
    }

}

UserReporteesView.propTypes = {
    user: PropTypes.object.isRequired,
    title: PropTypes.string.isRequired,
    mappedOn: PropTypes.instanceOf(Date).isRequired,
    onClose: PropTypes.func
}

UserReporteesView.defaultProps = {
    onClose: Utils.emptyFn
}

export default UserReporteesView;
