Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.KnobWidget = React.createClass({
    knobItem: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        totalCount: React.PropTypes.number,
        activeCount: React.PropTypes.number,
        id: React.PropTypes.string.isRequired,
        radialColor: React.PropTypes.string,
        activeText: React.PropTypes.string,
        totalText: React.PropTypes.string,
        innerTextRender: React.PropTypes.any
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            totalCount: 0,
            activeCount: 0,
            id: "",
            radialColor: "",
            totalText: "",
            activeText:"",
            innerTextRender:{}
        };
    },
    componentDidMount: function () {
        this.knobItem = new ProgressBar.Circle("#" + this.props.id, {
            color: this.props.radialColor,
            strokeWidth: 7,
            trailWidth: 7,
            trailColor: "#e2e8e9",
            duration: 2000
        });
        this.setState({
            loadingState: 'loaded'
        });
    },
    componentDidUpdate: function () {
        if (this.knobItem != null) {
            var totalCount = this.props.totalCount;
            var activeCount = this.props.activeCount;
            var progressValue = (activeCount / totalCount);

            this.knobItem.animate(progressValue, {
                duration: 250
            });
        }
    },
    componentWillUnmount: function () {
        if (this.knobItem != null) {
            this.knobItem.destroy();
        }
    },
    render: function () {
        return (
            <div className="user-count-metric-progress">
                <div id={this.props.id} className="progress-box"/>
                <div className="progress-text text-center">
                    { (typeof this.props.innerTextRender === "function") ?
                        this.props.innerTextRender()
                        :
                    <div className='knobtext'>
                        <div className='totaltext'>
                            {this.props.totalText != "" ? this.props.totalText : S.getLocaleText("admin.dashboardView.knobWidget.totalCount")}
                        </div>
                        <div className='totalvalue'>
                            {this.props.totalCount}
                        </div>
                        <div className='activetext'>
                            {this.props.activeText != "" ? this.props.activeText : S.getLocaleText("admin.dashboardView.knobWidget.activeCount")}
                        </div>
                        <div className='activevalue'>
                            {this.props.activeCount}
                        </div>
                    </div>}
                </div>
            </div>
        );
    }
});
