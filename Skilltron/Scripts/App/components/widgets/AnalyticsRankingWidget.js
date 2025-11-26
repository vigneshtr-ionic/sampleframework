Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.AnalyticsRankingWidget = React.createClass({

    propTypes: {
        title : React.PropTypes.string.isRequired,
        labelName : React.PropTypes.string.isRequired,
        items : React.PropTypes.arrayOf(React.PropTypes.object).isRequired,
        defaultContainerHeight : React.PropTypes.number,
        headerDefaultHeight : React.PropTypes.number,
        noDataMessage : React.PropTypes.string
    },

    getDefaultProps:function() {
      return {
          defaultContainerHeight : 120,
          headerDefaultHeight: 60,
          minContainerHeight : 40,
          notes: "",
          noDataMessage: ""
        };
    },

    render: function(){
        if(this.props.items.length === 0) {
            return this.showEmptyData();
        }
        var countValues = this.props.items.map(function(o){return o.value;});
        var maxValue = Math.max(1,Math.maxOfArray(countValues));
        var displayitems = this.props.items.slice(0,3).sort(function(a, b) {
            return  parseFloat(b.value) - parseFloat(a.value);
        });

        if(displayitems.length >= 2){
            var temp = displayitems[1];
            displayitems[1] = displayitems[0];
            displayitems[0] = temp;
        }

        if(displayitems.length === 2){
            var emptyitem = new Skilltron.model.analytics.RankingModelItem();
            displayitems.splice(2,0,emptyitem);
        }
        else if(displayitems.length === 1)
        {
            var emptyitem = new Skilltron.model.analytics.RankingModelItem();
            displayitems.splice(0,0,emptyitem);
            displayitems.splice(2,0,emptyitem);
        }

        var badgeicons = ["icon-silver-medal","icon-gold-medal","icon-copper-medal"];

        var itemBars = displayitems.map(function(item,i){
            var containerheight = ((item.value * (this.props.defaultContainerHeight - this.props.headerDefaultHeight)) / maxValue)+this.props.minContainerHeight;
            var headerheight = this.props.defaultContainerHeight + this.props.minContainerHeight - containerheight;

           /* if(containerheight < (this.props.headerDefaultHeight)
            {
                bottom = this.props.headerDefaultHeight;
            } */

            if(item.id != 0) {
                return ( <div className={i === 0 ? "col-md-offset-1 col-md-3 col-xs-4 container-fluid" : "col-md-3 col-xs-4  container-fluid"}  key={i}>
                        <div style={{height: headerheight+ 'px'}} className="ranking-tile-text">
                            <span>{ item.name }</span></div>
                        <div style={{ height: containerheight+'px' }}
                             className="position-relative ranking-bar">
                            <div className="center-align hidden-xs">{"{0} {1}".format(item.value,this.props.labelName)}</div>
                            <div className="center-align hidden-sm hidden-md hidden-lg">{"{0}".format(item.value)}</div>
                        </div>
                        <AppIcon ctrCls="badgeicon" iconCls={badgeicons[i]} />
                    </div>
                );
            }
            else {
                return ( <div className={i === 0 ? "col-md-offset-1 col-md-3 col-xs-4  container-fluid" : "col-md-3 col-xs-4  container-fluid"} key={i}>
                        <div style={{height: headerheight+ 'px'}} className="ranking-tile-text">
                            <span>{ item.name }</span></div>
                        <div style={{ height: containerheight+'px' }}
                             className="position-relative">
                            <div className="center-align" />
                        </div>
                            <AppIcon ctrCls="badgeicon" iconCls={badgeicons[i]} />
                    </div>
                );
            }
        },this);

        return (
            <div className={this.props.clsName +" row rankingwidget"}>
                <div className="title">{this.props.title}
                    <div className="hidden-sm hidden-md hidden-lg tile-notes">{"# in {0}".format(this.props.labelName)} </div>
                     <div className="hidden-xs tile-notes">{this.props.notes ? "* {0}".format(this.props.notes) : this.props.notes} </div>
                </div>

                <div className="ranking-bar-container">
                    {itemBars}
                </div>
            </div>
        );
    },
    showEmptyData : function () {
        return (
            <div className={this.props.clsName +" row rankingwidget"}>
                <div className="title">{this.props.title}
                    <div className="hidden-sm hidden-md hidden-lg tile-notes">{"# in {0}".format(this.props.labelName)} </div>
                    <div className="hidden-xs tile-notes">{this.props.notes ? "* {0}".format(this.props.notes) : this.props.notes} </div>
                </div>
                <div className="ranking-bar-container nodata-field">
                    {this.props.noDataMessage != "" ? this.props.noDataMessage : S.getLocaleText("widgets.common.noDataFound")}
                </div>
            </div>
        );
    }
});
