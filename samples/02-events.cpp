// event_queue.cpp — a priority queue for timed application events
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <optional>
#include <queue>
#include <string>
#include <unordered_set>
#include <utility>
#include <vector>

using Clock = std::chrono::steady_clock;
using Milliseconds = std::chrono::milliseconds;

struct Event {
    std::uint64_t id;
    Clock::time_point deadline;
    std::string name;
    int priority;
};

struct EventOrder {
    bool operator()(const Event& a, const Event& b) const {
        if (a.deadline != b.deadline)
            return a.deadline > b.deadline;

        if (a.priority != b.priority)
            return a.priority < b.priority;

        return a.id > b.id;
    }
};

class EventQueue {
public:
    std::uint64_t schedule(
        Clock::time_point when,
        std::string name,
        int priority = 0
    ) {
        const auto id = next_id_++;
        pending_.push(Event{
            id,
            when,
            std::move(name),
            priority
        });
        active_.insert(id);
        return id;
    }

    bool cancel(std::uint64_t id) {
        return active_.erase(id) != 0;
    }

    std::optional<Event> pop_ready(Clock::time_point now) {
        discard_cancelled();

        if (pending_.empty())
            return std::nullopt;

        const auto& first = pending_.top();

        if (first.deadline > now)
            return std::nullopt;

        Event result = first;
        pending_.pop();
        active_.erase(result.id);
        return result;
    }

    std::optional<Clock::time_point> next_deadline() {
        discard_cancelled();

        if (pending_.empty())
            return std::nullopt;

        return pending_.top().deadline;
    }

    [[nodiscard]] std::size_t size() const noexcept {
        return active_.size();
    }

    [[nodiscard]] bool empty() const noexcept {
        return active_.empty();
    }

private:
    void discard_cancelled() {
        while (!pending_.empty()) {
            if (active_.count(pending_.top().id))
                break;
            pending_.pop();
        }
    }

    std::priority_queue<
        Event,
        std::vector<Event>,
        EventOrder
    > pending_;

    std::unordered_set<std::uint64_t> active_;
    std::uint64_t next_id_ = 1;
};

static void print_event(const Event& event)
{
    std::cout << "dispatch #" << event.id
              << " [" << event.priority << "] "
              << event.name << '\n';
}

int main()
{
    EventQueue queue;
    const auto start = Clock::now();

    queue.schedule(start + Milliseconds(10), "initialize", 5);
    queue.schedule(start + Milliseconds(20), "refresh-cache", 2);
    const auto cancelled = queue.schedule(
        start + Milliseconds(15), "deprecated-task"
    );

    queue.schedule(start + Milliseconds(20), "flush-buffer", 9);
    queue.schedule(start + Milliseconds(50), "shutdown", 1);

    queue.cancel(cancelled);

    while (const auto deadline = queue.next_deadline()) {
        while (const auto event = queue.pop_ready(*deadline)) {
            print_event(*event);
        }
    }

    std::cout << "pending events: " << queue.size() << '\n';
    return 0;
}
