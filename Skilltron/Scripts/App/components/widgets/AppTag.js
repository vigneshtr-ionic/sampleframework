import React from "react";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.AppTag = React.createClass({
    propTypes: {
        title: React.PropTypes.string.isRequired,
        titles:React.PropTypes.array,
        ctrCls: React.PropTypes.string,
        iconCls: React.PropTypes.string,
        isNewIcon: React.PropTypes.bool,
        uniqueId: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            iconCls: "",
            isNewIcon: false,
            uniqueId: ""
        };
    },
    hasTitles: function(){
        var {titles} = this.props;
        return titles && titles.length > 1;
    },
    getTitles: function(){
        var {titles} = this.props;
        return this.hasTitles() && titles.filter(title => title && title.trim() !='').join(', ');
    },
    renderTitles: function(){
        var {uniqueId, titles,title} = this.props;
        const titleCount = titles.length;
        if(this.hasTitles()) {
           return  (<span className="tag-text" data-dz-unique-id={uniqueId ? `app-tag-text-${uniqueId}` : undefined}
            title={this.getTitles()}
           >
                {`${titles[0]} +${titleCount -1}`}
            </span>
                    );
        } else {
            return  (<span className="tag-text" data-dz-unique-id={uniqueId ? `app-tag-text-${uniqueId}` : undefined}>
                        {`${titleCount>0 ? titles[titleCount - 1]:title}`}
                    </span>);
        }
    },
    render: function () {
        var {uniqueId, titles} = this.props;
        var icon = (this.props.iconCls !== "") ?
            <AppIcon iconCls={this.props.iconCls} ctrCls={"icon-buzz-clock"} isNewIcon={this.props.isNewIcon}/> : "";
        var title = this.props.title;
        if(titles && titles.length>0){
            title = this.renderTitles();
        } else {
            if (String.isRichText(title)) {
                title = (<span className="tag-text" 
                                data-dz-unique-id={uniqueId ? `app-tag-text-${uniqueId}` : undefined}
                                            dangerouslySetInnerHTML={{__html: title.sanitizeForXSS()}}/>);
            } else {
                title = (<span className="tag-text" data-dz-unique-id={uniqueId ? `app-tag-text-${uniqueId}` : undefined}>
                    {title}
                </span>);
            }
        }
        <span className={"tag-text"}>{this.props.title}</span>
        return (
            <div className={"tag-container {0}".format(this.props.ctrCls)} data-dz-unique-id={uniqueId ? `app-tag-1743699076284-${uniqueId}` : undefined}>
                {icon}
                {title}
            </div>
        );
    }
});