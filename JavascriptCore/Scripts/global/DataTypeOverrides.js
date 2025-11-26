(function () {

    // Below functions will be added automatically to Array's prototype
    if (!Array.prototype.insertAt) {
        Array.prototype.insertArrayAt = function (index, arrayToInsert) {
            this.splice.apply(this, [index, 0].concat(arrayToInsert));
        };
    }

    if (!Array.prototype.shuffle) {
        Array.prototype.shuffle = function() {
            var counter = this.length;

            // While there are elements in the array
            while (counter > 0) {
                // Pick a random index
                var index = Math.floor(Math.random() * counter);

                // Decrease counter by 1
                counter--;

                // And swap the last element with it
                var temp = this[counter];
                this[counter] = this[index];
                this[index] = temp;
            }
            ;
        }
    }

    if (!Array.prototype.contains) {
        Array.prototype.contains = function (value) {
            return this.indexOf(value) !== -1;
        };
    }

    if (!Array.prototype.containsAll) {
        Array.prototype.containsAll = function (values) {
            var result = true;
            for (var i = 0 ; i < values.length; i++) {
                if (!this.contains(values[i])) {
                    result = false;
                    break;
                }
            }
            return result;
        };
    }

    if (!Array.prototype.remove) {
        Array.prototype.remove = function (val) {
            var i = this.indexOf(val);
            return i > -1 ? this.splice(i, 1) : [];
        };
    }

    if (!Array.prototype.groupBy) {
        Array.prototype.groupBy = function (f) {
            var groups = {};
            this.forEach(function(o) {
                var group = JSON.stringify(f(o));
                groups[group] = groups[group] || [];
                groups[group].push(o);  
            });
    
            return Object.keys(groups).map(function (group) {
                return { 'key' : group, 'values': groups[group] }; 
            }); 
        }; 
    }

    if (!Array.prototype.findAndRemove) {
        Array.prototype.findAndRemove = function (findFunction) {
            // First find the item to delete, using the findFunction
            var itemToDelete = this.find(findFunction), removedItem = null;;

            // Remove using the our "remove" utility method
            if (itemToDelete) {
                this.remove(itemToDelete);
                removedItem = itemToDelete;
            }

            return removedItem;
        };
    }

    if (!Array.prototype.joinHumanized) {
        Array.prototype.joinHumanized = function (delimiter, lastSeparator) {
            var formattedOutput = "";
            if (this.length <= 1) {
                formattedOutput = this.join(delimiter);
            } else if (this.length === 2) {
                formattedOutput = this.join(lastSeparator);
            } else {
                var a = this.slice(0, this.length - 1);
                formattedOutput = [a.join(delimiter), a[this.length - 1]].join(lastSeparator);
            }
            return formattedOutput;
        }
    }

    // Below functions will be added automatically to String class' prototype
    String.format = String.prototype.format = function () {
        var i = 0;
        var string = (typeof (this) == "function" && !(i++)) ? arguments[0] : this;
        var iLen = arguments.length;
        for (; i < iLen; i++)
            string = string.replace(/\{\d+?\}/, arguments[i]);

        return string;
    };

    String.prototype.sanitizeForXSS = function () {
        var rMatch = new RegExp("/<script[\s\S]*?>[\s\S]*?<\/script>/gi");
        var string = this.replace(/<script[\s\S]*?>/g, " ").replace(/<\/script>/g, " ");

        var htmlEvents = ['onafterprint', "onbeforeprint", "onbeforeunload", "onerror", "onhashchange", "onload", "onmessage", "onoffline", "ononline", "onpagehide", "onpageshow", "onpopstate", "onresize", "onstorage", "onunload", "onblur", "onchange", "oncontextmenu", "onfocus", "oninput", "oninvalid", "onreset", "onsearch", "onselect", "onsubmit", "onkeydown", "onkeypress", "onkeyup", "onclick", "ondblclick", "onmousedown", "onmousemove", "onmouseout", "onmouseover", "onmouseup", "onmousewheel", "onwheel", "ondrag", "ondragend", "ondragenter", "ondragleave", "ondragover", "ondragstart", "ondrop", "onscroll",, "oncopy", "oncut", "onpaste", "onabort", "oncanplay", "oncanplaythrough", "oncuechange", "ondurationchange", "onemptied", "onended", "onerror", "onloadeddata", "onloadedmetadata", "onloadstart", "onpause", "onplay", "onplaying", "onprogress", "onratechange", "onseeked", "onseeking", "onstalled", "onsuspend", "ontimeupdate", "onvolumechange", "onwaiting", "ontoggle"];

        htmlEvents.forEach(function(eventName){
            var eventList = [];
            var indexOccurence = string.toLocaleLowerCase().indexOf(eventName, 0);
            while(indexOccurence >= 0) {
                eventList.push({index: indexOccurence, event: string.substring(indexOccurence, indexOccurence + eventName.length)});
                indexOccurence = string.toLocaleLowerCase().indexOf(eventName, indexOccurence + 1);
            }

            eventList.forEach(el =>{
                string = string.substring(0, el.index) + el.event.slice(0,2) + ' ' + el.event.slice(2) + string.substring(el.index + el.event.length)
            })
        });

        // This will add space in between the javascript and colon. So the inline function wont execute.
        const regexForInlineFunctions = /<a\s+[^>]*>/gi;
        const sanitizedString = string.replace(regexForInlineFunctions, match => match.replace(/javascript:/gi, 'javascript :'));
       const domPurifyOptions = {
            ADD_TAGS: ["iframe","use"],
            ALLOW_UNKNOWN_PROTOCOLS: true
        };

        return DOMPurify.sanitize(sanitizedString, domPurifyOptions);
    };

    String.prototype.replaceAll = function (strTarget, strSubString) {
        var strText = this;
        var intIndexOfMatch = strText.indexOf(strTarget);
        while (intIndexOfMatch != -1) {
            strText = strText.replace(strTarget, strSubString);
            intIndexOfMatch = strText.indexOf(strTarget);
        }
        return (strText);
    };

    if (!String.prototype.startsWith) {
        String.prototype.startsWith = function(searchString, position){
            position = position || 0;
            return this.substr(position, searchString.length) === searchString;
        };
    }

    if (!String.prototype.isUrl) {
        String.prototype.isUrl = function () {
            var regexp = /^(ftp|http|https):\/\/(\w+:{0,1}\w*@)?(\S+)(:[0-9]+)?(\/|\/([\w#!:.?+=&%@!\-\/]))?/;
            return regexp.test(this);
        }
    }

    String.newlineToLineBreak = function (inputText) {
        return inputText.replace(/(?:\r\n|\r|\n)/g, "<br />");
    };

    String.lineBreakToNewline = function (inputHtml) {
        return inputHtml.replace(/<br\s*[\/]?>/gi, "\n");
    };

    String.isRichText = function (text) {
        return text ? /(<([^>]+)>)/ig.test(text) : false;
    };

    String.isRichTextEmpty = function (text) {
        if (text.replace(/<(?:.|\n)*?>/gm, '').replace(/\&nbsp;/g, '').trim().length === 0)
            return true;
        else
            return false;
    };

    // Below functions will be added automatically to Math class
    Math.inRange = function (val, num, delta) {
        return Math.between(val, num - delta, num + delta);
    };

    Math.between = function (val, value1, value2) {
        var actualMin = Math.min(value1, value2),
            actualMax = Math.max(value1, value2);
        return (val >= actualMin && val <= actualMax);
    };

    Math.maxOfArray = function (numArray) {
        return Math.max.apply(null, numArray);
    };

    Math.minOfArray = function (numArray) {
        return Math.min.apply(null, numArray);
    };

    // Returns back string formatted as MM:SS
    Date.formatToTimeString = function (milliseconds) {
        var totalSeconds = Math.round(milliseconds / 1000);
        var minutes = Math.floor(totalSeconds / 60);
        var seconds = totalSeconds % 60;

        // Converting 0:60 to 1:00
        if (seconds === 60) {
            seconds = 0;
            minutes++;
        }

        if (minutes < 10) {
            minutes = "0" + minutes;
        }
        if (seconds < 10) {
            seconds = "0" + seconds;
        }

        return "{0}:{1}".format(minutes, seconds);
    };

    Date.formatToHumanizedText = function (seconds, getOnlyText = false) {
        // accepts input as a seconds and convert it in readable time value
        // eg: input as 100 and output : 3 min 20 sec
        var duration = moment.duration(seconds, 's');
        var years = duration.years();
        var months = duration.months();		
        var days = duration.days();
        var hours = duration.hours();
        var minutes = duration.minutes();
        var seconds = duration.seconds();

        var text = getOnlyText ? "" : [];
		var i = 0; 
        if(years > 0) {
            var yearsText = years === 1 ? S.getLocaleText("common.year") : S.getLocaleText("common.years");
            getOnlyText ? text += years + " " + yearsText + " "
                        : text.push(<span key={i++}>{years} <span className='time-duration'>{yearsText} </span></span>);
        }
        if(months > 0) {
            var monthsText = months === 1 ? S.getLocaleText("common.month") : S.getLocaleText("common.months");
            getOnlyText ? text += months + " " + monthsText + " "
                        : text.push(<span key={i++}>{months} <span className='time-duration'>{monthsText} </span></span>);
        }
        if (days > 0) {
            var daysText = days === 1 ? S.getLocaleText("common.dayText") : S.getLocaleText("common.daysText");
            getOnlyText ? text += days + " " + daysText + " "
                        : text.push(<span key={i++}>{days} <span className='time-duration'>{daysText} </span></span>);
        }
        if (hours > 0) {
            var hoursText = hours === 1 ? S.getLocaleText("common.hr") : S.getLocaleText("common.hrs");
            getOnlyText ? text += hours + " " + hoursText + " "
                        : text.push(<span key={i++}>{hours} <span className='time-duration'>{hoursText} </span></span>);
        }
        if (minutes > 0) {
            var minutesText = minutes === 1 ? S.getLocaleText("common.min") : S.getLocaleText("common.mins");
            getOnlyText ? text += minutes + " " + minutesText + " "
                        : text.push(<span key={i++}>{minutes} <span className='time-duration'>{minutesText} </span></span>);
        }
        if (seconds > 0) {
            var secondsText = seconds === 1 ? S.getLocaleText("common.sec") : S.getLocaleText("common.secs");
            getOnlyText ? text += seconds + " " + secondsText + " "
                        : text.push(<span key={i++}>{seconds} <span className='time-duration'>{secondsText}</span></span>);
        }
        return text;
    };

})();
