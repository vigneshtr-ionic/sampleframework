/**
 * Created by ragu on 21-06-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
SkilltronUI.view.admin.LiveClassFilters = React.createClass({

    propTypes: {
        filter: React.PropTypes.number,
        onFilterChange: React.PropTypes.func,
        onRefreshClick: React.PropTypes.func.isRequired
    },

    getDefaultProps:function () {
      return {
          filter:3, // Default it should be in Participants
          onFilterChange:Utils.emptyFn,
          onRefreshClick:Utils.emptyFn
      }
    },


    render: function () {
        var buttonContentArray = [
            S.getLocaleText("admin.liveClassDashboard.classFilters.participantsButtonLabel"),
            S.getLocaleText("admin.liveClassDashboard.classFilters.receivingStreamButtonLabel"),
            S.getLocaleText("admin.liveClassDashboard.connectingButtonLabel"),
            S.getLocaleText("admin.liveClassDashboard.notReceivingButtonLabel")
        ];
        var filterCounts = this.props.filterCounts;
        var buttonElements = [];

        buttonContentArray.forEach(function (buttonContent, index) {
            var activeFilter = "";
            var filterPosition = 3;
            var className, iconCls;

            var countValue = 0;
            if (index === 0) {
                filterPosition = 3;
                className = 'participants';
                iconCls = 'participants';
                countValue = filterCounts.participants;
            }
            else if (index === 1) {
                filterPosition = 1;
                className = 'good';
                iconCls = 'receiving';
                countValue = filterCounts.receiving;
            }
            else if (index === 2) {
                filterPosition = 0;
                className = 'medium';
                iconCls = 'connecting';
                countValue = filterCounts.connecting;
            }
            else {
                filterPosition = 2;
                className = 'bad';
                iconCls = 'not-receiving';
                countValue = filterCounts.notreceiving;
            }

            if (filterPosition === this.props.filter) {
                activeFilter = "active";
            }

            buttonElements.push(<div className={"filter-item col-xs-12 "+className+" "+activeFilter } data-position={filterPosition}
                                     onClick={this.changeFilter}
                                     key={index}>
                <AppIcon iconCls={"icon-"+iconCls} ctrCls={"col-xs-2 filter-icons "+className}/>
                <div className="col-xs-8">{buttonContent}</div>
                <div className="col-xs-2 row-count">{countValue}</div>
            </div>);
        }, this);

        return (<div className="dashboard-counts-container col-xs-12">
            {buttonElements}
            <div className="filter-item">
                <AppButton buttonLabel="" clickHandler={this.refreshClick}
                           buttonIconCls="icon-refresh"
                           buttonCls=""/>
            </div>
        </div>);
    },

    refreshClick: function () {
        this.props.onRefreshClick();
    },
    changeFilter: function (event) {
        this.props.onFilterChange(event.currentTarget.getAttribute('data-position'));
    }
});
